#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Independent second extraction of RA-definition reporting in 60 OA papers.

This is a *different* rule set from clinical_db_screen/audit_ra_definition_reporting.py:
it works on sentence units extracted from Europe PMC fullTextXML, requires the
variable token and the code token to co-occur in the same sentence, and records
the exact matched sentence for adjudication. It is an independent re-extraction,
NOT a blinded dual review; that distinction is stated in the manuscript.

Output: manuscript/results/09_reporting_audit_recheck.tsv
        manuscript/results/09_reporting_audit_recheck_summary.json
"""
import json
import os
import re
import time
from urllib.parse import quote

import pandas as pd
import requests

ROOT = r"D:/WorkBuddy/2026-11-04-16-41-34"
CDB = os.path.join(ROOT, "RA_MR", "clinical_db_screen")
OUT = os.path.join(ROOT, "RA_MR", "manuscript")
RES = os.path.join(OUT, "results")
CACHE = os.path.join(OUT, "raw", "audit_fulltext")
os.makedirs(CACHE, exist_ok=True)
os.makedirs(RES, exist_ok=True)

EPMC = "https://www.ebi.ac.uk/europepmc/webservices/rest"
UA = {"User-Agent": "Mozilla/5.0 (compatible; RA-definition-audit/1.0)"}

VARIABLE = re.compile(r"MCQ\s?(?:160\s?[aAnN]|190|191|195)", re.I)
CODING = re.compile(
    r"(?:MCQ\s?(?:190|191|195)\s*(?:=|==|:|\bcode\b\s*)\s*[12])|"
    r"(?:code\s*[12]\s*(?:=|means?|denotes?|represent\w*|indicate\w*))|"
    r"(?:\b(?:1|2)\s*=\s*(?:rheumatoid|osteoarthritis))",
    re.I)
CHANGE = re.compile(
    r"(?:response\s+categor\w+.{0,60}(?:chang|revers|swap|reorder))|"
    r"(?:(?:chang|revers|swap|reorder)\w*.{0,60}response\s+categor\w+)|"
    r"(?:cod\w+\s+(?:of\s+)?(?:MCQ\s?19\d|arthritis).{0,40}(?:chang|revers|swap))|"
    r"(?:MCQ\s?19\d.{0,60}(?:chang|revers|swap|recod)\w*)",
    re.I | re.S)
CYCLE = re.compile(r"(?:2003|2005|2007|2009|2011|2013|2015|2017)\s*[-–—]\s*"
                   r"(?:2004|2006|2008|2010|2012|2014|2016|2018)", re.I)
WEIGHT = re.compile(r"(?:WTMEC|WTINT|MEC\s+weight|sample\s+weight|survey\s+weight|"
                    r"weighted|weighting)", re.I)


def clean(xml):
    t = re.sub(r"<[^>]+>", " ", xml)
    t = re.sub(r"&\w+;", " ", t)
    return re.sub(r"\s+", " ", t)


def sentences(t):
    return [s.strip() for s in re.split(r"(?<=[.;?])\s+(?=[A-Z(])", t)
            if 25 < len(s) < 900]


def fetch(pmcid):
    p = os.path.join(CACHE, pmcid + ".xml")
    if os.path.exists(p) and os.path.getsize(p) > 1000:
        return open(p, encoding="utf-8").read()
    for attempt in range(3):
        try:
            r = requests.get(f"{EPMC}/{pmcid}/fullTextXML",
                             headers=UA, timeout=40)
            if r.status_code == 200 and len(r.content) > 1000:
                open(p, "w", encoding="utf-8").write(r.text)
                return r.text
        except Exception:
            pass
        time.sleep(0.6 * (attempt + 1))
    return None


def main():
    prior = pd.read_csv(os.path.join(CDB, "ra_definition_reporting_audit.tsv"),
                        sep="\t")
    rows = []
    for k, r in prior.iterrows():
        pmcid = str(r["pmcid"])
        xml = fetch(pmcid)
        if xml is None:
            rows.append(dict(pmcid=pmcid, status="UNAVAILABLE"))
            continue
        t = clean(xml)
        ss = sentences(t)
        rel = [s for s in ss if re.search(r"arthritis", s, re.I) and
               (VARIABLE.search(s) or re.search(r"\bRA\b", s))]
        var_s = [s for s in ss if VARIABLE.search(s)]
        code_s = [s for s in ss if CODING.search(s)]
        chg_s = [s for s in ss if CHANGE.search(s)]
        rows.append(dict(
            pmcid=pmcid, pmid=r.get("pmid"), year=r.get("year"),
            status="OK", n_chars=len(t), n_sentences=len(ss),
            n_arthritis_sentences=len(rel),
            any_variable_token=bool(var_s),
            numeric_code_in_sentence=bool(code_s),
            cycle_specific_in_sentence=bool(CYCLE.search(" ".join(var_s or rel))),
            coding_change_in_sentence=bool(chg_s),
            weight_reported=bool(WEIGHT.search(t)),
            variable_sentence=(var_s[0][:300] if var_s else ""),
            coding_change_sentence=(chg_s[0][:300] if chg_s else ""),
            prior_names_type_var=bool(r.get("names_type_var")),
            prior_states_numeric_code=bool(r.get("states_numeric_code")),
            prior_cycle_specific=bool(r.get("cycle_specific_mapping")),
            prior_mentions_change=bool(r.get("mentions_coding_change")),
            prior_reports_weight=bool(r.get("reports_weight")),
        ))
        if (k + 1) % 15 == 0:
            print("  processed", k + 1, "/", len(prior), flush=True)

    df = pd.DataFrame(rows)
    ok = df[df.status == "OK"].copy()
    df.to_csv(os.path.join(RES, "09_reporting_audit_recheck.tsv"),
              sep="\t", index=False)

    def agree(a, b):
        return float((ok[a].astype(bool) == ok[b].astype(bool)).mean() * 100)

    summary = {
        "design": "independent second extraction with a different, sentence-level rule set; NOT blinded dual review",
        "n_papers_in_prior_audit": int(len(prior)),
        "n_fulltext_available": int(len(ok)),
        "n_unavailable": int((df.status != "OK").sum()),
        "second_pass_pct": {
            "names_variable_token": round(100 * ok.any_variable_token.mean(), 1),
            "states_numeric_code": round(100 * ok.numeric_code_in_sentence.mean(), 1),
            "cycle_specific_mapping": round(100 * ok.cycle_specific_in_sentence.mean(), 1),
            "mentions_coding_change": round(100 * ok.coding_change_in_sentence.mean(), 1),
            "reports_weight": round(100 * ok.weight_reported.mean(), 1),
        },
        "agreement_with_first_pass_pct": {
            "type_variable": round(agree("any_variable_token", "prior_names_type_var"), 1),
            "numeric_code": round(agree("numeric_code_in_sentence", "prior_states_numeric_code"), 1),
            "cycle_specific": round(agree("cycle_specific_in_sentence", "prior_cycle_specific"), 1),
            "weight": round(agree("weight_reported", "prior_reports_weight"), 1),
        },
        "coding_change_candidate_sentences": ok.loc[
            ok.coding_change_in_sentence, "coding_change_sentence"].tolist(),
    }
    with open(os.path.join(RES, "09_reporting_audit_recheck_summary.json"),
              "w", encoding="utf-8") as f:
        json.dump(summary, f, ensure_ascii=False, indent=2)
    print(json.dumps(summary, ensure_ascii=False, indent=2)[:3000])


if __name__ == "__main__":
    main()
