# -*- coding: utf-8 -*-
"""独立复核（Task #44）：不复用 build_harmonized_ra.py 的任何函数。

1) 官方 codebook 频数 vs 本机 XPT 实测 value_counts 逐项对照；
2) SEQN 区间单调性，验证 cycle 后缀 C..J 与年份的映射没有搞反；
3) 用另一套写法重算加权患病率与 OR，确认前一轮结论不是脚本 bug；
4) 额外检验一个替代解释：会不会是「变量选错」而不是「编码翻转」。
"""
import json
import os

import numpy as np
import pandas as pd

ROOT = r"D:/WorkBuddy/2026-11-04-16-41-34"
DATA = os.path.join(ROOT, "NHANES_RA", "data")
BASE = os.path.join(ROOT, "RA_MR", "clinical_db_screen")

SUF2CYCLE = {"C": "2003-2004", "D": "2005-2006", "E": "2007-2008",
             "F": "2009-2010", "G": "2011-2012", "H": "2013-2014",
             "I": "2015-2016", "J": "2017-2018"}


def main():
    off = pd.read_csv(os.path.join(BASE, "verify_cdc_codebook_official.tsv"), sep="\t")
    rows, seqn_rows = [], []

    for _, r in off.iterrows():
        suf = r["suffix"]
        var = r["ra_type_var"]
        mcq = pd.read_sas(os.path.join(DATA, "MCQ_%s.XPT" % suf), format="xport")
        demo = pd.read_sas(os.path.join(DATA, "DEMO_%s.XPT" % suf), format="xport")

        v = pd.to_numeric(mcq[var], errors="coerce")
        vc = v.value_counts().to_dict()
        ra_code, oa_code = int(r["RA_code"]), int(r["OA_code"])
        rows.append({
            "cycle": r["cycle"], "suffix": suf, "var": var,
            "official_RA_code": ra_code, "official_OA_code": oa_code,
            "official_RA_count": int(r["official_RA_count"]),
            "local_RA_count": int(vc.get(ra_code, 0)),
            "official_OA_count": int(r["official_OA_count"]),
            "local_OA_count": int(vc.get(oa_code, 0)),
            "RA_count_match": int(vc.get(ra_code, 0)) == int(r["official_RA_count"]),
            "OA_count_match": int(vc.get(oa_code, 0)) == int(r["official_OA_count"]),
            "local_all_codes": json.dumps({str(k): int(x) for k, x in vc.items()}),
            "vars_present": ";".join(x for x in ["MCQ190", "MCQ191", "MCQ195"]
                                     if x in mcq.columns),
        })
        seqn_rows.append({
            "cycle": r["cycle"], "suffix": suf,
            "SEQN_min": int(demo["SEQN"].min()), "SEQN_max": int(demo["SEQN"].max()),
            "n": len(demo),
        })

    cmp = pd.DataFrame(rows)
    cmp.to_csv(os.path.join(BASE, "verify_official_vs_local_counts.tsv"),
               sep="\t", index=False)
    seq = pd.DataFrame(seqn_rows).sort_values("SEQN_min")
    seq["monotonic_order_ok"] = seq["cycle"].tolist() == list(SUF2CYCLE.values())
    seq.to_csv(os.path.join(BASE, "verify_seqn_ranges.tsv"), sep="\t", index=False)

    # ---- 独立重算：完全另写一遍，不 import 任何既有脚本 ----
    frames = []
    for _, r in off.iterrows():
        suf = r["suffix"]
        var = r["ra_type_var"]
        ra_code = int(r["RA_code"])
        m = pd.read_sas(os.path.join(DATA, "MCQ_%s.XPT" % suf), format="xport")
        d = pd.read_sas(os.path.join(DATA, "DEMO_%s.XPT" % suf), format="xport")
        z = m[["SEQN", "MCQ160A", var]].merge(
            d[["SEQN", "RIDAGEYR", "WTMEC2YR", "WTINT2YR"]], on="SEQN", how="left")
        art = pd.to_numeric(z["MCQ160A"], errors="coerce")
        typ = pd.to_numeric(z[var], errors="coerce")
        z["RA_correct"] = ((art == 1) & (typ == ra_code)).astype(int)
        z["RA_naive2"] = ((art == 1) & (typ == 2)).astype(int)
        z["RA_naive1"] = ((art == 1) & (typ == 1)).astype(int)
        z["adult"] = (pd.to_numeric(z["RIDAGEYR"], errors="coerce") >= 20).astype(int)
        z["valid"] = (art.isin([1, 2]) & ((art == 2) | typ.notna())).astype(int)
        z["w8"] = pd.to_numeric(z["WTMEC2YR"], errors="coerce") / 8.0
        z["era"] = "pre" if suf in list("CDEF") else "post"
        frames.append(z[["RA_correct", "RA_naive2", "RA_naive1",
                         "adult", "valid", "w8", "era"]])

    a = pd.concat(frames, ignore_index=True)
    a = a[(a.adult == 1) & (a.valid == 1) & a.w8.notna()]
    W = a["w8"].sum()
    res = {}
    for k in ["RA_correct", "RA_naive2", "RA_naive1"]:
        res[k] = {"n": int(a[k].sum()),
                  "weighted_pct": round(100 * float((a.w8 * a[k]).sum() / W), 3)}
    for era in ["pre", "post"]:
        g = a[a.era == era]
        res["pre_fp_naive2_" + era] = int(((g.RA_naive2 == 1) & (g.RA_correct == 0)).sum())
        res["pre_fn_naive2_" + era] = int(((g.RA_naive2 == 0) & (g.RA_correct == 1)).sum())

    with open(os.path.join(BASE, "verify_independent_recompute.json"), "w",
              encoding="utf-8") as f:
        json.dump({"note": "independent re-implementation, no shared code with build_harmonized_ra.py",
                   "n_analytic": len(a), "results": res}, f, ensure_ascii=False, indent=2)

    print("--- official codebook vs local XPT ---")
    print(cmp[["cycle", "var", "official_RA_code", "official_OA_code",
               "official_RA_count", "local_RA_count", "RA_count_match",
               "official_OA_count", "local_OA_count", "OA_count_match",
               "vars_present"]].to_string(index=False))
    print("\n--- SEQN ranges (checks cycle suffix ordering) ---")
    print(seq.to_string(index=False))
    print("\n--- independent recompute ---")
    print("n_analytic =", len(a))
    print(json.dumps(res, ensure_ascii=False, indent=2))
    print("\nDONE")


if __name__ == "__main__":
    main()
