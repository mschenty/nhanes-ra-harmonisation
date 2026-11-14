# -*- coding: utf-8 -*-
"""近期 NHANES-RA 论文「RA 定义报告完整性」小样本审计（首选方向 T1 的补充证据）。

抽样：Europe PMC，TITLE_ABS 限定、2023-2026、开放获取 PubMed 文献，取最近 N 篇，
逐篇抓 PMC 全文，客观记录是否报告：
  - 关节炎主问题变量名 (MCQ160A)
  - 关节炎分型变量名 (MCQ190/191/195)
  - 数值编码（如 MCQ195 = 2）
  - 是否按 cycle 区分变量名
  - 是否提及 2011 年响应选项编码变化
不做「对错」判定，只报告可核查的报告要素。
"""
import json
import os
import re
import time
import urllib.parse
import urllib.request

import pandas as pd

BASE = r"D:/WorkBuddy/2026-11-04-16-41-34/RA_MR/clinical_db_screen"
RAW = os.path.join(BASE, "raw")
REST = "https://www.ebi.ac.uk/europepmc/webservices/rest"
N_TARGET = 60

# Upper bound tightened to the actual search-execution date (2026-11-07).
# An earlier draft used 2026-12-31, a future date relative to execution.
# No record can have FIRST_PDATE after the execution date, so the retrieved
# set (149 records) and all archived audit results are unchanged.
Q = ('TITLE_ABS:"rheumatoid arthritis" AND TITLE_ABS:NHANES '
     'AND FIRST_PDATE:[2023-01-01 TO 2026-11-07] '
     'AND OPEN_ACCESS:Y AND SRC:MED')

PAT_TYPE_VAR = re.compile(r"MCQ\s?(?:190|191|195)", re.I)
PAT_MAIN_VAR = re.compile(r"MCQ\s?160\s?[aAnN]", re.I)
PAT_CODE = re.compile(
    r"MCQ\s?(?:190|191|195|160\s?[aA])\s*(?:=|==|:|\bwas\b|\bvalue\b)\s*[12]\b"
    r"|(?:code|value|response)\s*(?:of|=|:)?\s*[12]\s*(?:for|=\"|=\s)?\s*rheumatoid"
    r"|rheumatoid arthritis\s*\(?\s*(?:MCQ\s?\d+)?\s*[=:]\s*[12]", re.I)
PAT_CHANGE = re.compile(
    r"response categor\w+ (?:have |has |had )?changed|coding (?:has |have )?changed|"
    r"recoded|reversed|swapped|harmoniz\w*|changed (?:the )?(?:numeric )?cod", re.I)
PAT_CYCLE = re.compile(r"(19|20)\d{2}\s*[-–~to]+\s*(19|20)?\d{2,4}", re.I)
PAT_WT = re.compile(r"WTMEC2YR|WTINT2YR|sampling weight|survey weight|survey-weighted", re.I)


def fetch(url, timeout=50, retries=2):
    for k in range(retries):
        try:
            req = urllib.request.Request(url, headers={"User-Agent": "WorkBuddy/1.0"})
            with urllib.request.urlopen(req, timeout=timeout) as r:
                return r.read().decode("utf-8", errors="replace")
        except Exception:
            if k == retries - 1:
                return ""
            time.sleep(1.0 * (k + 1))
    return ""


def strip_tags(s):
    s = re.sub(r"<[^>]+>", " ", s)
    for a, b in [("&lt;", "<"), ("&gt;", ">"), ("&amp;", "&"), ("&nbsp;", " ")]:
        s = s.replace(a, b)
    return re.sub(r"\s+", " ", s).strip()


def main():
    url = REST + "/search?" + urllib.parse.urlencode({
        "query": Q, "format": "json", "pageSize": "100",
        "resultType": "core", "sort": "FIRST_PDATE_D desc"})
    res = json.loads(fetch(url) or "{}")
    hits = res.get("resultList", {}).get("result", [])
    print("EPMC pooled hits (all years recent):", res.get("hitCount"),
          "| returned:", len(hits), flush=True)
    with open(os.path.join(RAW, "audit_pool.json"), "w", encoding="utf-8") as f:
        json.dump(res, f, ensure_ascii=False, indent=1)

    rows = []
    for h in hits:
        pmcid = h.get("pmcid", "")
        if not pmcid:
            continue
        xml = fetch("%s/%s/fullTextXML" % (REST, pmcid))
        if not xml:
            rows.append({"pmcid": pmcid, "pmid": h.get("pmid", ""),
                         "year": h.get("pubYear", ""),
                         "title": (h.get("title") or "")[:180],
                         "journal": h.get("journalTitle", ""),
                         "status": "FULLTEXT_UNAVAILABLE"})
        else:
            text = strip_tags(xml)
            tv = sorted(set(m.group(0).replace(" ", "") for m in PAT_TYPE_VAR.finditer(text)))
            cy = PAT_CYCLE.findall(text)
            rows.append({
                "pmcid": pmcid, "pmid": h.get("pmid", ""),
                "year": h.get("pubYear", ""),
                "first_date": h.get("firstPublicationDate", ""),
                "title": (h.get("title") or "")[:180],
                "journal": h.get("journalTitle", ""),
                "status": "OK",
                "n_chars": len(text),
                "names_MCQ160A": bool(PAT_MAIN_VAR.search(text)),
                "names_type_var": bool(tv),
                "type_vars_named": ";".join(tv),
                "n_type_vars_named": len(tv),
                "states_numeric_code": bool(PAT_CODE.search(text)),
                "cycle_specific_mapping": len(tv) >= 2,
                "mentions_coding_change": bool(PAT_CHANGE.search(text)),
                "reports_weight": bool(PAT_WT.search(text)),
                "cycle_ranges": ";".join("-".join(x) for x in cy[:4]),
            })
        if len(rows) >= N_TARGET:
            break
        time.sleep(0.2)

    df = pd.DataFrame(rows)
    df.to_csv(os.path.join(BASE, "ra_definition_reporting_audit.tsv"),
              sep="\t", index=False)
    ok = df[df.status == "OK"]
    summ = {
        "query": Q,
        "n_pool": res.get("hitCount"),
        "n_audited": len(df),
        "n_fulltext_ok": len(ok),
        "pct_names_MCQ160A": round(100 * ok.names_MCQ160A.mean(), 1) if len(ok) else None,
        "pct_names_type_var": round(100 * ok.names_type_var.mean(), 1) if len(ok) else None,
        "pct_states_numeric_code": round(100 * ok.states_numeric_code.mean(), 1) if len(ok) else None,
        "pct_cycle_specific": round(100 * ok.cycle_specific_mapping.mean(), 1) if len(ok) else None,
        "pct_mentions_coding_change": round(100 * ok.mentions_coding_change.mean(), 1) if len(ok) else None,
        "pct_reports_weight": round(100 * ok.reports_weight.mean(), 1) if len(ok) else None,
        "caveat": "regex-based objective extraction; manual verification required before publication",
    }
    with open(os.path.join(BASE, "ra_definition_reporting_audit_summary.json"),
              "w", encoding="utf-8") as f:
        json.dump(summ, f, ensure_ascii=False, indent=2)
    print(json.dumps(summ, ensure_ascii=False, indent=2), flush=True)
    print("\nDONE | audited=%d" % len(df))


if __name__ == "__main__":
    main()
