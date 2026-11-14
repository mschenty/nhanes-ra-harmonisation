#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Evidence layer 4: CDC official CAPI questionnaire PDF originals.

Extracts the arthritis-type question block from the three downloaded official
questionnaire PDFs and writes machine-readable + human-readable evidence files.

Input : verify_raw/MCQ_{C,F,G}_questionnaire_{2003,2009,2011}.pdf
Output: verify_questionnaire_extracts.tsv
        verify_questionnaire_extracts.md
        verify_questionnaire_summary.json

No interpretation is baked in: the script stores verbatim text windows and
only flags which numeric codes/keywords appear.
"""
import os
import re
import json
import hashlib

from pypdf import PdfReader

BASE = os.path.dirname(os.path.abspath(__file__))
RAW = os.path.join(BASE, "verify_raw")

PDFS = [
    ("2003-2004", "C", "MCQ190", "MCQ_C_questionnaire_2003.pdf",
     "https://wwwn.cdc.gov/nchs/data/nhanes/public/2003/questionnaires/sp_mcq_c.pdf"),
    ("2009-2010", "F", "MCQ191", "MCQ_F_questionnaire_2009.pdf",
     "https://wwwn.cdc.gov/nchs/data/nhanes/public/2009/questionnaires/mcq_f.pdf"),
    ("2011-2012", "G", "MCQ195", "MCQ_G_questionnaire_2011.pdf",
     "https://wwwn.cdc.gov/nchs/data/nhanes/public/2011/questionnaires/mcq.pdf"),
]

# The question number is printed as MCQ.190 / MCQ 190 / MCQ.195 etc.
QNUM = re.compile(r"MCQ\s*[._]?\s*(190|191|195)\b", re.I)
KEYS = ["RHEUMATOID ARTHRITIS", "Rheumatoid arthritis",
        "OSTEOARTHRITIS", "Osteoarthritis", "degenerative arthritis",
        "Psoriatic arthritis"]


def all_text(path):
    reader = PdfReader(path)
    return "\n".join((p.extract_text() or "") for p in reader.pages)


def window(txt, var, span=900):
    """Return the first text window around the target question number."""
    target = var.replace("MCQ", "")
    pat = re.compile(r"MCQ\s*[._]?\s*0*" + target + r"\b", re.I)
    hits = list(pat.finditer(txt))
    if not hits:
        return "", 0
    # prefer the hit whose surrounding text contains an arthritis label
    best = hits[0]
    for h in hits:
        seg = txt[h.start():h.start() + span]
        if re.search(r"rheumatoid arthritis", seg, re.I):
            best = h
            break
    start = max(0, best.start() - 120)
    seg = txt[start:best.start() + span]
    return re.sub(r"[ \t]+", " ", seg), len(hits)


def detect(seg):
    """Structural (not semantic) flags for the evidence table."""
    low = seg.lower()
    return {
        "mentions_rheumatoid": "rheumatoid arthritis" in low,
        "mentions_osteoarthritis": "osteoarthritis" in low,
        "mentions_degenerative": "degenerative arthritis" in low,
        "mentions_psoriatic": "psoriatic arthritis" in low,
    }


def main():
    rows = []
    for cycle, suf, var, fn, url in PDFS:
        path = os.path.join(RAW, fn)
        if not os.path.exists(path):
            rows.append(dict(cycle=cycle, suffix=suf, variable=var, file=fn,
                             status="MISSING", url=url))
            continue
        txt = all_text(path)
        seg, nhits = window(txt, var)
        flags = detect(seg)
        with open(path, "rb") as fh:
            md5 = hashlib.md5(fh.read()).hexdigest()
        rows.append(dict(
            cycle=cycle, suffix=suf, variable=var, file=fn,
            bytes=os.path.getsize(path), md5=md5,
            n_question_markers=nhits,
            status="OK" if seg else "QUESTION_NOT_FOUND",
            ra_mentioned=int(flags["mentions_rheumatoid"]),
            oa_mentioned=int(flags["mentions_osteoarthritis"]),
            degenerative_mentioned=int(flags["mentions_degenerative"]),
            psoriatic_mentioned=int(flags["mentions_psoriatic"]),
            url=url,
            verbatim_window=seg.replace("\n", " | "),
        ))
        print(f"{cycle} {var}: status={rows[-1]['status']} "
              f"markers={nhits} RA={flags['mentions_rheumatoid']} "
              f"OA={flags['mentions_osteoarthritis']} "
              f"degenerative={flags['mentions_degenerative']}")

    import pandas as pd
    df = pd.DataFrame(rows)
    df.to_csv(os.path.join(BASE, "verify_questionnaire_extracts.tsv"),
              sep="\t", index=False)

    with open(os.path.join(BASE, "verify_questionnaire_extracts.md"), "w",
              encoding="utf-8") as f:
        f.write("# CDC official CAPI questionnaire PDF: verbatim evidence\n\n")
        f.write("Source: CDC/NCHS NHANES questionnaire PDFs (URLs in the TSV). "
                "Text below is extracted verbatim; line breaks are shown as ` | `.\n\n")
        for r in rows:
            f.write(f"## {r['cycle']} — {r['variable']} ({r['file']})\n\n")
            f.write(f"- URL: {r['url']}\n")
            f.write(f"- MD5: `{r.get('md5', '')}`\n")
            f.write(f"- status: `{r['status']}`; question markers: "
                    f"{r.get('n_question_markers', 0)}\n\n")
            f.write("```text\n" + r.get("verbatim_window", "") + "\n```\n\n")

    summary = {
        "layer": "CDC official CAPI questionnaire PDF originals",
        "n_pdfs": len(rows),
        "all_ok": all(r.get("status") == "OK" for r in rows),
        "files": [{"cycle": r["cycle"], "variable": r["variable"],
                   "md5": r.get("md5", ""), "status": r["status"]}
                  for r in rows],
    }
    with open(os.path.join(BASE, "verify_questionnaire_summary.json"), "w",
              encoding="utf-8") as f:
        json.dump(summary, f, ensure_ascii=False, indent=2)
    print("all_ok:", summary["all_ok"])


if __name__ == "__main__":
    main()
