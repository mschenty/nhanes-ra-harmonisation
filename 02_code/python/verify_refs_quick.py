# -*- coding: utf-8 -*-
"""Quick independent Europe PMC verification of the core methodological refs."""
import json
import requests

E = "https://www.ebi.ac.uk/europepmc/webservices/rest/search"
QS = [
    ("STROBE", 'TITLE:"Strengthening the Reporting of Observational Studies in Epidemiology"'),
    ("Lumley survey", 'TITLE:"Analysis of complex survey samples"'),
    ("SII original", 'TITLE:"Systemic immune-inflammation index predicts prognosis"'),
    ("PIV original", 'TITLE:"pan-immune-inflammation value"'),
    ("self-report arthritis validity", 'TITLE:"self-reported arthritis" AND (TITLE:valid* OR ABSTRACT:valid*)'),
    ("self-report RA validity", 'TITLE:"self-reported rheumatoid arthritis"'),
    ("misclassification RR", 'TITLE:"Bias due to misclassification"'),
    ("NHANES analytic guidelines", 'TITLE:"National Health and Nutrition Examination Survey" AND TITLE:analytic'),
]

for tag, q in QS:
    try:
        j = requests.get(E, params={"query": q, "format": "json",
                                    "pageSize": "6", "resultType": "core"},
                         timeout=30).json()
        print("===", tag, "hits", j.get("hitCount"))
        for x in j.get("resultList", {}).get("result", [])[:5]:
            print("   ", x.get("pmid"), x.get("pmcid"), x.get("pubYear"),
                  x.get("journalTitle"), "|", (x.get("title") or "")[:115],
                  "| DOI", x.get("doi"))
    except Exception as e:
        print(tag, "ERR", type(e).__name__, e)

print("\n=== selected recent NHANES-RA PMCIDs ===")
for pmcid in ["PMC12043720", "PMC12440480", "PMC11283113", "PMC12065310",
              "PMC11323649", "PMC12918516", "PMC13546693"]:
    try:
        q = "EXT_ID:" + pmcid + " AND SRC:PMC"
        j = requests.get(E, params={"query": q, "format": "json",
                                    "pageSize": "1", "resultType": "core"},
                         timeout=30).json()
        rs = j.get("resultList", {}).get("result", [])
        if rs:
            x = rs[0]
            print(pmcid, "|", x.get("pmid"), "|", x.get("pubYear"), "|",
                  x.get("journalTitle"), "|", (x.get("title") or "")[:110],
                  "| DOI", x.get("doi"))
        else:
            print(pmcid, "| NOT FOUND by EXT_ID; trying PMCID field")
            j = requests.get(E, params={"query": "PMCID:" + pmcid,
                                        "format": "json", "pageSize": "1",
                                        "resultType": "core"}, timeout=30).json()
            rs = j.get("resultList", {}).get("result", [])
            if rs:
                x = rs[0]
                print("   ", x.get("pmid"), x.get("pubYear"),
                      x.get("journalTitle"), (x.get("title") or "")[:100],
                      x.get("doi"))
            else:
                print("    NOT FOUND")
    except Exception as e:
        print(pmcid, "ERR", type(e).__name__)
