# -*- coding: utf-8 -*-
"""RA 临床数据库 × 基础数据库整合发文：精确查新 v2。

v1 的教训（保留在 epmc_novelty_scan.py / .log 作方法学溯源）：
  Europe PMC 默认检索全文，参考文献里出现 "NHANES" 也会命中；
  再加 `sort=CITED desc` 使 top hits 变成无关的 Heart Disease and Stroke
  Statistics。v1 的 hitCount（如 RA+NHANES = 2819）虚高约 10 倍，不可用。

v2 修正：
  1) 全部疾病/方法词限定到 TITLE_ABS（标题 + 摘要）；
  2) 不按引用排序，默认相关性；关键检索额外按 FIRST_PDATE_D desc 取最新；
  3) 统一 AND SRC:MED，只统计 PubMed 收录文献。
"""
import json
import os
import time
import urllib.parse
import urllib.request

import pandas as pd

BASE = r"D:/WorkBuddy/2026-11-04-16-41-34/RA_MR/clinical_db_screen"
RAW = os.path.join(BASE, "raw")
API = "https://www.ebi.ac.uk/europepmc/webservices/rest/search"
os.makedirs(RAW, exist_ok=True)

MED = " AND SRC:MED"
# Upper bound = actual search-execution date (2026-11-07); earlier draft
# used 2026-12-31. Archived hit counts are unchanged because no record
# can be dated after the execution date.
RECENT = " AND FIRST_PDATE:[2023-01-01 TO 2026-11-07]"
RA = 'TITLE_ABS:"rheumatoid arthritis"'
NH = "TITLE_ABS:NHANES"
OMICS = "(TITLE_ABS:GEO OR TITLE_ABS:transcriptom* OR TITLE_ABS:bioinformatic* OR TITLE_ABS:\"Gene Expression Omnibus\" OR TITLE_ABS:multi-omics)"
US = '(TITLE_ABS:ultrasound OR TITLE_ABS:ultrasonograph* OR TITLE_ABS:"power Doppler" OR TITLE_ABS:sonograph*)'
BONE = '(TITLE_ABS:"bone mineral density" OR TITLE_ABS:osteoporosis OR TITLE_ABS:DXA OR TITLE_ABS:"bone loss")'

QUERIES = {
    "01_ra_nhanes": RA + " AND " + NH,
    "02_ra_nhanes_omics": RA + " AND " + NH + " AND " + OMICS,
    "03_ra_nhanes_mr": RA + " AND " + NH + ' AND TITLE_ABS:"Mendelian randomization"',
    "04_ra_nhanes_mortality": RA + " AND " + NH + " AND (TITLE_ABS:mortality OR TITLE_ABS:survival OR TITLE_ABS:prognosis)",
    "05_ra_inflammatory_index": RA + " AND " + NH + ' AND (TITLE_ABS:"inflammatory index" OR TITLE_ABS:SII OR TITLE_ABS:NLR OR TITLE_ABS:PIV OR TITLE_ABS:"pan-immune-inflammation")',
    "06_ra_ukb": RA + ' AND TITLE_ABS:"UK Biobank"',
    "07_ra_ukb_omics": RA + ' AND TITLE_ABS:"UK Biobank" AND (TITLE_ABS:proteom* OR TITLE_ABS:metabolom* OR TITLE_ABS:genom*)',
    "08_ra_geo_transcriptome": RA + " AND (TITLE_ABS:GEO OR TITLE_ABS:transcriptom* OR TITLE_ABS:\"RNA-seq\")",
    "09_ra_singlecell": RA + ' AND (TITLE_ABS:"single-cell" OR TITLE_ABS:scRNA)',
    "10_ra_mr": RA + ' AND TITLE_ABS:"Mendelian randomization"',
    "11_ra_mr_omics": RA + ' AND TITLE_ABS:"Mendelian randomization" AND (TITLE_ABS:GEO OR TITLE_ABS:"single-cell" OR TITLE_ABS:"machine learning" OR TITLE_ABS:colocalization)',
    "12_ra_ml": RA + ' AND (TITLE_ABS:"machine learning" OR TITLE_ABS:"deep learning")',
    "13_ra_ultrasound": RA + " AND " + US,
    "14_ra_ultrasound_omics": RA + " AND " + US + " AND (TITLE_ABS:transcriptom* OR TITLE_ABS:GEO OR TITLE_ABS:biomarker OR TITLE_ABS:synovial)",
    "15_ra_ultrasound_ml": RA + " AND " + US + ' AND (TITLE_ABS:"machine learning" OR TITLE_ABS:radiomic* OR TITLE_ABS:"deep learning" OR TITLE_ABS:AI)',
    "16_ra_bone": RA + " AND " + BONE,
    "17_ra_bone_nhanes": RA + " AND " + BONE + " AND " + NH,
    "18_ra_bone_omics": RA + " AND " + BONE + " AND (TITLE_ABS:GEO OR TITLE_ABS:transcriptom* OR TITLE_ABS:\"Mendelian randomization\" OR TITLE_ABS:omics)",
    "19_ra_shared_omics": RA + ' AND (TITLE_ABS:comorbid* OR TITLE_ABS:"shared") AND (TITLE_ABS:transcriptom* OR TITLE_ABS:"multi-omics" OR TITLE_ABS:bioinformatic*)',
    "20_ra_triangulation": RA + ' AND (TITLE_ABS:triangulat* OR TITLE_ABS:integrative OR TITLE_ABS:"multi-omics") AND (TITLE_ABS:NHANES OR TITLE_ABS:GWAS OR TITLE_ABS:GEO)',
    "21_ra_drug_repurposing": RA + ' AND (TITLE_ABS:"drug repurposing" OR TITLE_ABS:"drug repositioning" OR TITLE_ABS:CMap)',
    "22_ra_network_pharm": RA + ' AND (TITLE_ABS:"network pharmacology" OR TITLE_ABS:"network toxicology")',
    "23_ra_experimental_validation": RA + ' AND TITLE_ABS:"experimental validation"',
    "24_ra_vs_oa": RA + " AND TITLE_ABS:osteoarthritis AND (TITLE_ABS:NHANES OR TITLE_ABS:transcriptom* OR TITLE_ABS:biomarker OR TITLE_ABS:differential)",
}

# 需要额外取「最新 10 篇」的关键检索式
FRESH = ["02_ra_nhanes_omics", "14_ra_ultrasound_omics", "17_ra_bone_nhanes",
         "20_ra_triangulation", "24_ra_vs_oa", "05_ra_inflammatory_index"]

TREND = {
    "ra_nhanes": QUERIES["01_ra_nhanes"],
    "ra_nhanes_omics": QUERIES["02_ra_nhanes_omics"],
    "ra_inflammatory_index": QUERIES["05_ra_inflammatory_index"],
    "ra_ultrasound_omics": QUERIES["14_ra_ultrasound_omics"],
    "ra_bone_omics": QUERIES["18_ra_bone_omics"],
}


def epmc(query, page_size=10, sort=None, retries=3):
    params = {"query": query + MED, "format": "json",
              "pageSize": str(page_size), "resultType": "core"}
    if sort:
        params["sort"] = sort
    url = API + "?" + urllib.parse.urlencode(params)
    for k in range(retries):
        try:
            req = urllib.request.Request(url, headers={"User-Agent": "WorkBuddy/1.0"})
            with urllib.request.urlopen(req, timeout=45) as r:
                return json.loads(r.read().decode("utf-8"))
        except Exception as e:
            if k == retries - 1:
                return {"error": str(e), "hitCount": None, "resultList": {"result": []}}
            time.sleep(1.2 * (k + 1))
    return {"hitCount": None, "resultList": {"result": []}}


def brief(res):
    return [{
        "pmid": x.get("pmid", ""), "doi": x.get("doi", ""),
        "title": (x.get("title") or "").rstrip("."),
        "journal": x.get("journalTitle", ""), "year": x.get("pubYear", ""),
        "date": x.get("firstPublicationDate", ""),
        "cited": x.get("citedByCount", 0), "pmcid": x.get("pmcid", ""),
    } for x in res.get("resultList", {}).get("result", [])]


def main():
    summary, hits, trend = [], [], []
    for label, q in QUERIES.items():
        res = epmc(q)
        n = res.get("hitCount")
        r2 = epmc(q + RECENT, page_size=1)
        summary.append({
            "query_id": label, "query": q,
            "pubmed_hits_total": n, "pubmed_hits_2023_2026": r2.get("hitCount"),
            "share_recent": (round(r2["hitCount"] / n, 3)
                             if (n and r2.get("hitCount") is not None) else None),
            "error": res.get("error", ""),
        })
        for rank, x in enumerate(brief(res), 1):
            hits.append({"query_id": label, "mode": "relevance", "rank": rank, **x})
        if label in FRESH:
            fr = epmc(q, page_size=10, sort="FIRST_PDATE_D desc")
            for rank, x in enumerate(brief(fr), 1):
                hits.append({"query_id": label, "mode": "newest", "rank": rank, **x})
        with open(os.path.join(RAW, "v2_" + label + ".json"), "w",
                  encoding="utf-8") as f:
            json.dump(res, f, ensure_ascii=False, indent=1)
        t = brief(res)
        print("%-32s total=%-6s 2023+=%-5s | %s" %
              (label, n, r2.get("hitCount"), (t[0]["title"][:68] if t else "-")),
              flush=True)
        time.sleep(0.15)

    for label, q in TREND.items():
        for y in range(2018, 2027):
            r = epmc(q + " AND FIRST_PDATE:[%d-01-01 TO %d-12-31]" % (y, y),
                     page_size=1)
            trend.append({"query_id": label, "year": y,
                          "pubmed_hits": r.get("hitCount")})
            time.sleep(0.12)
        print("trend:", label, flush=True)

    pd.DataFrame(summary).to_csv(os.path.join(BASE, "epmc_scan_v2_summary.tsv"),
                                 sep="\t", index=False)
    pd.DataFrame(hits).to_csv(os.path.join(BASE, "epmc_scan_v2_hits.tsv"),
                              sep="\t", index=False)
    pd.DataFrame(trend).to_csv(os.path.join(BASE, "epmc_scan_v2_trend.tsv"),
                               sep="\t", index=False)
    with open(os.path.join(BASE, "epmc_scan_v2_summary.json"), "w",
              encoding="utf-8") as f:
        json.dump({"source": "Europe PMC REST, TITLE_ABS field-limited, SRC:MED",
                   "scan_date": "2026-11-07", "version": "v2_precise",
                   "n_queries": len(QUERIES), "summary": summary,
                   "trend": trend}, f, ensure_ascii=False, indent=2)
    print("\nDONE | queries=%d | hits=%d | trend=%d" %
          (len(summary), len(hits), len(trend)), flush=True)


if __name__ == "__main__":
    main()
