# -*- coding: utf-8 -*-
"""NHANES 2003-2018 RA 定义 harmonization 与错分量化（首选方向 pilot）。

核心事实（CDC 官方 codebook 核对）：
  MCQ190 (2003-2008) : 1=RA, 2=OA, 3=Other, 7/9=Refused/DK
  MCQ191 (2009-2010) : 1=RA, 2=OA, 3=PsA, 4=Other, 7/9=Refused/DK
  MCQ195 (2011-2018) : 1=OA/degenerative, 2=RA, 3=PsA, 4=Other, 7/9=Refused/DK
  即 2011-2012 cycle 起 RA/OA 的数值编码互换。
  CDC MCQ_G 变更说明原文: "MCQ195: Response categories have changed
  without changing the question (MCQ191) in 2009-2010."

本脚本交付：
  1) 可直接用于 survey-weighted 分析的 harmonized 个体级数据集；
  2) 三种定义下的病例数 / 加权患病率 / 错分交叉表；
  3) 一个可复用的 harmonize_ra() 函数。
"""
import json
import os

import numpy as np
import pandas as pd

ROOT = r"D:/WorkBuddy/2026-11-04-16-41-34"
DATA = os.path.join(ROOT, "NHANES_RA", "data")
OUT = os.path.join(ROOT, "RA_MR", "clinical_db_screen")

CYCLES = [
    ("C", "2003-2004", "MCQ190", 1, 2),
    ("D", "2005-2006", "MCQ190", 1, 2),
    ("E", "2007-2008", "MCQ190", 1, 2),
    ("F", "2009-2010", "MCQ191", 1, 2),
    ("G", "2011-2012", "MCQ195", 2, 1),
    ("H", "2013-2014", "MCQ195", 2, 1),
    ("I", "2015-2016", "MCQ195", 2, 1),
    ("J", "2017-2018", "MCQ195", 2, 1),
]
N_CYCLES = len(CYCLES)


def harmonize_ra(mcq, cycle_suffix):
    """按 cycle 返回 (RA, OA) 两个布尔序列；未知/拒答为 False。

    这是本项目建议的可复用 RA 定义函数。关键在于 ra_code 随 cycle 变化，
    绝不能跨 2011 年使用同一个数值规则。
    """
    spec = {c[0]: c for c in CYCLES}[cycle_suffix]
    _, _, var, ra_code, oa_code = spec
    if var not in mcq.columns:
        raise KeyError("%s not in MCQ_%s" % (var, cycle_suffix))
    arts = pd.to_numeric(mcq["MCQ160A"], errors="coerce") == 1
    v = pd.to_numeric(mcq[var], errors="coerce")
    return (arts & (v == ra_code)).fillna(False), (arts & (v == oa_code)).fillna(False)


def read_xpt(stem):
    return pd.read_sas(os.path.join(DATA, stem + ".XPT"), format="xport")


def pick(d, names):
    for n in names:
        if n in d.columns:
            return pd.to_numeric(d[n], errors="coerce")
    return pd.Series(np.nan, index=d.index)


def main():
    frames = []
    meta = []
    for suf, cyc, var, ra_code, oa_code in CYCLES:
        mcq = read_xpt("MCQ_" + suf)
        demo = read_xpt("DEMO_" + suf)
        d = mcq.merge(demo, on="SEQN", how="left", suffixes=("", "_d"))
        ra, oa = harmonize_ra(d, suf)
        v = pd.to_numeric(d[var], errors="coerce")
        arts = pd.to_numeric(d["MCQ160A"], errors="coerce")

        rec = pd.DataFrame({
            "SEQN": d["SEQN"].astype("int64"),
            "cycle": cyc, "suffix": suf, "ra_var": var,
            "ra_code": ra_code, "oa_code": oa_code,
            "MCQ160A": arts, "ra_var_value": v,
            "RA_harmonized": ra.astype(int),
            "OA_harmonized": oa.astype(int),
            "RA_naive_code2": (arts.eq(1) & v.eq(2)).fillna(False).astype(int),
            "RA_naive_code1": (arts.eq(1) & v.eq(1)).fillna(False).astype(int),
            "arthritis_any": arts.eq(1).fillna(False).astype(int),
            "age": pick(d, ["RIDAGEYR"]),
            "sex": pick(d, ["RIAGENDR"]),
            "race": pick(d, ["RIDRETH1"]),
            "pir": pick(d, ["INDFMPIR"]),
            "bmi": pick(d, ["BMXBMI"]),
            "wt_mec": pick(d, ["WTMEC2YR"]),
            "wt_int": pick(d, ["WTINT2YR"]),
            "psu": pick(d, ["SDMVPSU"]),
            "strata": pick(d, ["SDMVSTRA"]),
        })
        # 体格测量 BMX（8 个 cycle 全部可用），补 BMI / 腰围
        bmx = read_xpt("BMX_" + suf)
        bmx_keep = ["SEQN", "BMXBMI", "BMXWT", "BMXHT", "BMXWAIST"]
        bmx = bmx[[c for c in bmx_keep if c in bmx.columns]]
        rec = rec.drop(columns=[c for c in ["bmi"] if c in rec.columns])
        rec = rec.merge(bmx, on="SEQN", how="left")
        rec["bmi"] = pd.to_numeric(rec.get("BMXBMI"), errors="coerce")

        # CBC / BIOPRO 只在 D-J 存在
        for comp in ["CBC", "BIOPRO"]:
            p = os.path.join(DATA, "%s_%s.XPT" % (comp, suf))
            if not os.path.exists(p):
                continue
            lab = pd.read_sas(p, format="xport")
            keep = ["SEQN", "LBXWBCSI", "LBXLYPCT", "LBXMOPCT", "LBXNEPCT",
                    "LBDNENO", "LBXPLTSI", "LBXRDW", "LBXSAL", "LBXSCR",
                    "LBXSAPSI", "LBXSUA", "LBXSTP", "LBXSTR"]
            lab = lab[[c for c in keep if c in lab.columns]]
            rec = rec.merge(lab, on="SEQN", how="left")

        for c in ["LBXWBCSI", "LBXLYPCT", "LBXNEPCT", "LBDNENO", "LBXPLTSI"]:
            if c not in rec.columns:
                rec[c] = np.nan
        lymph = rec["LBXWBCSI"] * rec["LBXLYPCT"] / 100.0
        neut = rec["LBDNENO"]
        rec["SII"] = rec["LBXPLTSI"] * neut / lymph.replace(0, np.nan)
        rec["NLR"] = neut / lymph.replace(0, np.nan)
        rec["PLR"] = rec["LBXPLTSI"] / lymph.replace(0, np.nan)
        rec["log2_SII"] = np.log2(rec["SII"].where(rec["SII"] > 0))

        frames.append(rec)
        meta.append({
            "cycle": cyc, "suffix": suf, "ra_var": var,
            "ra_code_RA": ra_code, "ra_code_OA": oa_code,
            "n_total": len(rec),
            "n_arthritis_yes": int(rec["arthritis_any"].sum()),
            "n_RA_harmonized": int(rec["RA_harmonized"].sum()),
            "n_OA_harmonized": int(rec["OA_harmonized"].sum()),
            "n_RA_naive_code2": int(rec["RA_naive_code2"].sum()),
            "n_RA_naive_code1": int(rec["RA_naive_code1"].sum()),
            "has_CBC": os.path.exists(os.path.join(DATA, "CBC_%s.XPT" % suf)),
        })

    all_d = pd.concat(frames, ignore_index=True)
    all_d["wt_mec_pooled"] = all_d["wt_mec"] / N_CYCLES
    all_d["wt_int_pooled"] = all_d["wt_int"] / N_CYCLES
    all_d["era"] = np.where(all_d["suffix"].isin(list("CDEF")),
                            "2003-2010 (pre-flip)", "2011-2018 (post-flip)")
    all_d["adult20"] = (all_d["age"] >= 20).astype(int)
    # 有效 RA 判定信息：MCQ160A 明确回答 1/2，且（若为关节炎）ra_var 有值。
    # 注意：7 (Refused) / 9 (Don't know) 在 XPT 中是数值编码而非系统缺失，
    # 因此 notna() 会保留这些受访者；按本文操作性定义（病例 = 被该规则判为
    # RA 者，对照 = 同一分析样本中所有非病例）他们作为非病例留在患病率分母、
    # 回归样本与错分统计中。人数与「全部剔除」的敏感性分析见
    # manuscript/sensitivity_unknown_type.R 与补充材料表 S2。
    all_d["valid_ra_info"] = (
        all_d["MCQ160A"].isin([1, 2]) &
        ((all_d["MCQ160A"] == 2) | all_d["ra_var_value"].notna())
    ).astype(int)

    cols = ["SEQN", "cycle", "suffix", "era", "ra_var", "ra_code", "oa_code",
            "MCQ160A", "ra_var_value", "RA_harmonized", "OA_harmonized",
            "RA_naive_code2", "RA_naive_code1", "arthritis_any", "valid_ra_info",
            "adult20", "age", "sex", "race", "pir", "bmi", "wt_mec", "wt_int",
            "wt_mec_pooled", "wt_int_pooled", "psu", "strata",
            "LBXWBCSI", "LBXLYPCT", "LBDNENO", "LBXPLTSI", "LBXSAL",
            "LBXSAPSI", "LBXSCR", "LBXSUA", "LBXSTP", "SII", "NLR", "PLR",
            "log2_SII"]
    cols = [c for c in cols if c in all_d.columns]
    all_d[cols].to_csv(os.path.join(OUT, "nhanes_ra_harmonized.tsv"),
                       sep="\t", index=False)

    # ---- 描述与错分表 ----
    a = all_d[(all_d.adult20 == 1) & (all_d.valid_ra_info == 1)].copy()
    rows = []
    for defn in ["RA_harmonized", "RA_naive_code2", "RA_naive_code1",
                 "OA_harmonized", "arthritis_any"]:
        for era, g in [("ALL", a), ("2003-2010 (pre-flip)",
                                    a[a.era == "2003-2010 (pre-flip)"]),
                       ("2011-2018 (post-flip)",
                                    a[a.era == "2011-2018 (post-flip)"])]:
            w = g["wt_mec_pooled"].fillna(0)
            rows.append({
                "definition": defn, "era": era, "n_unweighted": int(g[defn].sum()),
                "weighted_cases_millions": round(float((w * g[defn]).sum()) / 1e6, 3),
                "weighted_prevalence_pct": round(
                    100 * float((w * g[defn]).sum()) / float(w.sum()), 3),
                "n_analytic": len(g),
            })
    desc = pd.DataFrame(rows)
    desc.to_csv(os.path.join(OUT, "ra_definition_prevalence.tsv"),
                sep="\t", index=False)

    xt = []
    for era, g in [("ALL", a), ("2003-2010 (pre-flip)",
                                a[a.era == "2003-2010 (pre-flip)"]),
                   ("2011-2018 (post-flip)",
                                a[a.era == "2011-2018 (post-flip)"])]:
        tab = pd.crosstab(g["RA_naive_code2"], g["RA_harmonized"])
        for n2 in [0, 1]:
            for hr in [0, 1]:
                xt.append({"era": era, "naive_code2": n2, "harmonized": hr,
                           "n": int(tab.loc[n2, hr]) if (n2 in tab.index and hr in tab.columns) else 0})
    cross = pd.DataFrame(xt)
    cross.to_csv(os.path.join(OUT, "ra_misclassification_crosstab.tsv"),
                 sep="\t", index=False)

    pre = a[a.era == "2003-2010 (pre-flip)"]
    false_pos = int(((pre.RA_naive_code2 == 1) & (pre.RA_harmonized == 0)).sum())
    false_neg = int(((pre.RA_naive_code2 == 0) & (pre.RA_harmonized == 1)).sum())
    summary = {
        "dataset": "NHANES 2003-2018, 8 cycles, local XPT",
        "n_persons_all": len(all_d),
        "n_adults_valid": len(a),
        "n_cycles": N_CYCLES,
        "code_flip": {
            "pre_2011": "MCQ190/MCQ191: 1=RA, 2=OA",
            "post_2011": "MCQ195: 1=OA, 2=RA",
            "cdc_note": "MCQ195: Response categories have changed without changing the question (MCQ191) in 2009-2010",
        },
        "cycle_meta": meta,
        "pre_flip_naive_code2_vs_harmonized": {
            "false_positive_cases_OA_labelled_RA": false_pos,
            "false_negative_cases_true_RA_missed": false_neg,
            "naive_cases": int(pre.RA_naive_code2.sum()),
            "harmonized_cases": int(pre.RA_harmonized.sum()),
        },
        "weighted_prevalence_all": desc[desc.era == "ALL"].to_dict("records"),
        "note": "Weighted estimates use WTMEC2YR/8; variance requires survey design (see companion R script).",
    }
    with open(os.path.join(OUT, "ra_harmonization_summary.json"), "w",
              encoding="utf-8") as f:
        json.dump(summary, f, ensure_ascii=False, indent=2)

    print(pd.DataFrame(meta)[["cycle", "ra_var", "ra_code_RA", "n_RA_harmonized",
                              "n_RA_naive_code2", "n_RA_naive_code1"]].to_string(index=False))
    print("\n--- Weighted prevalence (adults >=20, valid RA info) ---")
    print(desc[desc.era == "ALL"].to_string(index=False))
    print("\n--- Misclassification, pre-flip 2003-2010 ---")
    print("naive '==2' RA cases = %d ; harmonized RA = %d ; OA mislabelled as RA = %d ; true RA missed = %d"
          % (pre.RA_naive_code2.sum(), pre.RA_harmonized.sum(), false_pos, false_neg))
    print("\nDONE | persons=%d | adults_valid=%d" % (len(all_d), len(a)))


if __name__ == "__main__":
    main()
