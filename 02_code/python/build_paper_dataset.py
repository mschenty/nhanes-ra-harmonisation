#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Build the analysis dataset for the RA-definition harmonisation manuscript.

Reads the CBC-derived variables directly from the official CDC XPT files for
all eight cycles and computes four inflammatory indices (SII, NLR, PLR, PIV)
on a common analytic sample. No outcome modelling is done here; all
survey-weighted estimation lives in paper_analysis.R.

IMPORTANT (v2 revision): the 2003-2004 CBC is released as ``L25_C.XPT``
("Complete Blood Count with 5-part Differential - Whole Blood") rather than
``CBC_C.XPT``. It contains the same variables, the same derived-count formula
and the same Beckman Coulter MAXM method as CBC_D..CBC_J; the CDC codebook
states "There were no changes to the equipment, lab methods, or lab site from
the previous 2 years". v1 silently skipped this cycle because of the file-name
difference, which incorrectly restricted regression analyses to seven cycles.
v2 includes all eight cycles.

Input : clinical_db_screen/nhanes_ra_harmonized.tsv
        NHANES_RA/data/L25_C.XPT          (2003-2004)
        NHANES_RA/data/CBC_{D..J}.XPT    (2005-2018)
Output: manuscript/paper_dataset.tsv
        manuscript/paper_index_distributions.tsv
        manuscript/paper_misclassification_metrics.tsv
        manuscript/paper_dataset_summary.json
"""
import json
import os

import numpy as np
import pandas as pd

ROOT = r"D:/WorkBuddy/2026-11-04-16-41-34"
SRC = os.path.join(ROOT, "RA_MR", "clinical_db_screen", "nhanes_ra_harmonized.tsv")
XPT = os.path.join(ROOT, "NHANES_RA", "data")
OUT = os.path.join(ROOT, "RA_MR", "manuscript")

# Official CBC file name for each cycle (2003-2004 uses the L25_ series).
CBC_FILE = {
    "2003-2004": "L25_C.XPT",
    "2005-2006": "CBC_D.XPT",
    "2007-2008": "CBC_E.XPT",
    "2009-2010": "CBC_F.XPT",
    "2011-2012": "CBC_G.XPT",
    "2013-2014": "CBC_H.XPT",
    "2015-2016": "CBC_I.XPT",
    "2017-2018": "CBC_J.XPT",
}
CBC_VARS = ["LBXWBCSI", "LBXLYPCT", "LBDNENO", "LBXPLTSI",
            "LBDMONO", "LBXMOPCT", "LBXRDW"]


def main():
    d = pd.read_csv(SRC, sep="\t")
    d["SEQN"] = d["SEQN"].astype("int64")

    parts = []
    for cycle, fname in CBC_FILE.items():
        p = os.path.join(XPT, fname)
        if not os.path.exists(p):
            raise FileNotFoundError("Missing official CBC file: %s" % p)
        c = pd.read_sas(p, format="xport")
        keep = ["SEQN"] + [v for v in CBC_VARS if v in c.columns]
        missing = [v for v in CBC_VARS if v not in c.columns]
        if missing:
            raise ValueError("%s is missing CBC variables: %s" % (fname, missing))
        c = c[keep].copy()
        c["SEQN"] = c["SEQN"].astype("int64")
        c["cycle"] = cycle
        c = c.drop_duplicates(subset=["SEQN", "cycle"])
        parts.append(c)
        print("CBC %-9s %-12s rows=%5d" % (cycle, fname, len(c)))

    cbc = pd.concat(parts, ignore_index=True)
    rename = {v: v + "_cbc" for v in CBC_VARS}
    cbc = cbc.rename(columns=rename)

    d = d.merge(cbc, on=["SEQN", "cycle"], how="left")

    # Prefer values already present in the harmonised source; fill blanks from
    # the official CBC XPT. For 2003-2004 this populates the previously empty
    # columns; for later cycles it is a no-op verification of the same values.
    for v in CBC_VARS:
        src = pd.to_numeric(d[v], errors="coerce") if v in d.columns else pd.Series(np.nan, index=d.index)
        off = pd.to_numeric(d[v + "_cbc"], errors="coerce")
        d[v] = src.combine_first(off)
        d.drop(columns=[v + "_cbc"], inplace=True)

    lymph = d["LBXWBCSI"] * d["LBXLYPCT"] / 100.0
    lymph = lymph.where(lymph > 0, np.nan)
    neut, plt, mono_abs = d["LBDNENO"], d["LBXPLTSI"], d["LBDMONO"]

    d["SII"] = plt * neut / lymph
    d["NLR"] = neut / lymph
    d["PLR"] = plt / lymph
    d["PIV"] = neut * plt * mono_abs / lymph
    for k in ["SII", "NLR", "PLR", "PIV"]:
        d["log2_" + k] = np.log2(d[k].where(d[k] > 0))

    # RA vs OA comparison cohort: mutually exclusive self-reported types
    d["type_pair"] = np.where(d["RA_harmonized"] == 1, "RA",
                              np.where(d["OA_harmonized"] == 1, "OA", "other"))
    d["in_ra_oa"] = (d["type_pair"] != "other").astype(int)

    # valid analytic flags (documented, not silently dropped)
    d["adult_valid"] = ((d["adult20"] == 1) & (d["valid_ra_info"] == 1)).astype(int)
    d["has_all_indices"] = d[["SII", "NLR", "PLR", "PIV"]].notna().all(axis=1).astype(int)

    cols = ["SEQN", "cycle", "suffix", "era", "ra_var", "ra_code", "oa_code",
            "MCQ160A", "ra_var_value", "RA_harmonized", "OA_harmonized",
            "RA_naive_code2", "RA_naive_code1", "arthritis_any", "type_pair",
            "in_ra_oa", "valid_ra_info", "adult20", "adult_valid",
            "has_all_indices", "age", "sex", "race", "pir", "bmi",
            "wt_mec", "wt_int", "wt_mec_pooled", "wt_int_pooled", "psu", "strata",
            "LBXWBCSI", "LBXLYPCT", "LBDNENO", "LBXPLTSI", "LBDMONO",
            "LBXMOPCT", "LBXRDW", "LBXSAL", "LBXSAPSI", "LBXSCR", "LBXSUA",
            "LBXSTP", "SII", "NLR", "PLR", "PIV",
            "log2_SII", "log2_NLR", "log2_PLR", "log2_PIV"]
    cols = [c for c in cols if c in d.columns]
    d[cols].to_csv(os.path.join(OUT, "paper_dataset.tsv"), sep="\t", index=False)

    # index distributions on the eventual analytic sample
    a = d[(d.adult_valid == 1) & (d.has_all_indices == 1)].copy()
    rows = []
    for k in ["SII", "NLR", "PLR", "PIV"]:
        v = a[k].replace([np.inf, -np.inf], np.nan).dropna()
        rows.append(dict(index=k, n=len(v),
                         median=round(float(v.median()), 3),
                         q1=round(float(v.quantile(.25)), 3),
                         q3=round(float(v.quantile(.75)), 3),
                         p5=round(float(v.quantile(.05)), 3),
                         p95=round(float(v.quantile(.95)), 3)))
    pd.DataFrame(rows).to_csv(os.path.join(OUT, "paper_index_distributions.tsv"),
                              sep="\t", index=False)

    # unweighted misclassification metrics, by era
    mis = []
    for era, g in a.groupby("era"):
        ref, test = g["RA_harmonized"], g["RA_naive_code2"]
        tp = int(((ref == 1) & (test == 1)).sum())
        fp = int(((ref == 0) & (test == 1)).sum())
        fn = int(((ref == 1) & (test == 0)).sum())
        tn = int(((ref == 0) & (test == 0)).sum())
        n = tp + fp + fn + tn
        po = (tp + tn) / n
        pe = (((tp + fp) * (tp + fn) + (fn + tn) * (fp + tn)) / n ** 2)
        mis.append(dict(era=era, n=n, TP=tp, FP=fp, FN=fn, TN=tn,
                        sensitivity=round(tp / (tp + fn), 4) if tp + fn else np.nan,
                        specificity=round(tn / (tn + fp), 4) if tn + fp else np.nan,
                        PPV=round(tp / (tp + fp), 4) if tp + fp else np.nan,
                        NPV=round(tn / (tn + fn), 4) if tn + fn else np.nan,
                        kappa=round((po - pe) / (1 - pe), 4) if pe < 1 else np.nan))
    pd.DataFrame(mis).to_csv(os.path.join(OUT, "paper_misclassification_metrics.tsv"),
                             sep="\t", index=False)

    summary = {
        "n_all_records": int(len(d)),
        "n_adult_valid": int(d["adult_valid"].sum()),
        "n_analytic_all_indices": int(((d.adult_valid == 1) &
                                       (d.has_all_indices == 1)).sum()),
        "n_cycles_with_CBC": int(a["cycle"].nunique()),
        "indices": ["SII", "NLR", "PLR", "PIV"],
        "note": "survey-weighted estimates and all regression models are in paper_analysis.R",
    }
    with open(os.path.join(OUT, "paper_dataset_summary.json"), "w",
              encoding="utf-8") as f:
        json.dump(summary, f, ensure_ascii=False, indent=2)

    print("all records:", len(d))
    print("adult valid:", summary["n_adult_valid"])
    print("analytic with all 4 indices:", summary["n_analytic_all_indices"])
    print(pd.DataFrame(rows).to_string(index=False))
    print(pd.DataFrame(mis).to_string(index=False))


if __name__ == "__main__":
    main()
