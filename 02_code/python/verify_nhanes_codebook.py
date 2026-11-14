# -*- coding: utf-8 -*-
"""独立核验（用户 2026-11-07 21:35 质疑）：编码翻转是否为「本机数据问题」。

三条互不依赖的证据链：
  A) 直接下载 CDC 官方 codebook 原始 HTML（非 AI 摘要），解析官方取值标签与频数；
  B) 重新下载 CDC 官方 XPT，与本机文件做字节数 + MD5 逐字节比对；
  C) 用官方频数与本机 XPT 实测 value_counts 逐项对照（另见 verify_nhanes_recompute.py）。

产物全部落在 clinical_db_screen/verify_raw/ 与 verify_*.tsv，可存档复核。
"""
import hashlib
import html as htmllib
import json
import os
import re
import time
import urllib.request

import pandas as pd

ROOT = r"D:/WorkBuddy/2026-11-04-16-41-34"
LOCAL = os.path.join(ROOT, "NHANES_RA", "data")
BASE = os.path.join(ROOT, "RA_MR", "clinical_db_screen")
RAW = os.path.join(BASE, "verify_raw")
os.makedirs(RAW, exist_ok=True)

CDC = "https://wwwn.cdc.gov/Nchs/Data/Nhanes/Public/%s/DataFiles/%s"

CYCLES = [
    ("C", "2003", "2003-2004", "MCQ190"),
    ("D", "2005", "2005-2006", "MCQ190"),
    ("E", "2007", "2007-2008", "MCQ190"),
    ("F", "2009", "2009-2010", "MCQ191"),
    ("G", "2011", "2011-2012", "MCQ195"),
    ("H", "2013", "2013-2014", "MCQ195"),
    ("I", "2015", "2015-2016", "MCQ195"),
    ("J", "2017", "2017-2018", "MCQ195"),
]
UA = {"User-Agent": "Mozilla/5.0 (compatible; WorkBuddy verification)"}


def get(url, timeout=90, retries=3):
    for k in range(retries):
        try:
            r = urllib.request.urlopen(urllib.request.Request(url, headers=UA),
                                       timeout=timeout)
            return r.read(), r.status, r.headers
        except Exception as e:
            if k == retries - 1:
                return None, "ERR " + str(e)[:110], {}
            time.sleep(1.5 * (k + 1))
    return None, "ERR", {}


def flatten(seg):
    """把 HTML 片段摊成 | 分隔的纯文本，便于正则抽 codebook 频数表。"""
    s = re.sub(r"<[^>]+>", "|", seg)
    s = htmllib.unescape(s)
    s = re.sub(r"\s+", " ", s)
    s = re.sub(r"(\|\s*)+", "|", s)
    return s


def section_for(t, var):
    """定位 'Variable Name: <var>' 所在段落，截到下一个变量段之前。"""
    # 优先找 codebook 正文中的 "Variable Name:" 后紧跟变量名的位置
    pat = re.compile(r"Variable Name:\s*\|?\s*" + var + r"\b", re.I)
    hits = [m.start() for m in pat.finditer(flatten(t))]
    # flatten 会改变偏移，这里改用原始 HTML 上的宽松定位
    anchors = [m.start() for m in re.finditer(r"Variable Name:", t, re.I)]
    for a in anchors:
        window = flatten(t[a:a + 400])
        if re.search(r"\b" + var + r"\b", window):
            start = a
            # 下一个变量段
            nxt = [m.start() for m in re.finditer(r"Variable Name:", t[start + 20:], re.I)]
            end = start + 20 + nxt[0] if nxt else min(len(t), start + 9000)
            return t[max(0, start - 1500):end]
    return ""


def parse_codes(seg):
    """从摊平后的段落里抽 (code, label, count, cumulative)。

    v2 修复：v1 用 finditer 的正则消费了行尾分隔符，导致隔行丢失表项
    （表现为只抽到 1/3/7 或 1/3/9）。改为按 | 切成 token 后滑动窗口匹配，
    不消费相邻项。
    """
    s = flatten(seg)
    i = s.find("Code or Value")
    if i < 0:
        return []
    tok = [x.strip() for x in s[i:].split("|")]
    out = []
    for k in range(len(tok) - 3):
        a, b, c, d = tok[k], tok[k + 1], tok[k + 2], tok[k + 3]
        if (re.fullmatch(r"\d{1,5}", a) and b and
                re.fullmatch(r"\d{1,7}", c) and re.fullmatch(r"\d{1,7}", d) and
                not re.match(r"^(Count|Cumulative|Code)", b, re.I) and
                not re.search(r"\d{4,}", b)):
            out.append((int(a), b, int(c), int(d)))
    seen, uniq = set(), []
    for x in out:
        if x[0] not in seen:
            seen.add(x[0])
            uniq.append(x)
    return uniq[:14]


def meta_of(seg, key):
    s = flatten(seg)
    m = re.search(re.escape(key) + r"\|([^|]{3,220}?)\|", s)
    return m.group(1).strip() if m else ""


def main():
    rows, md5rows, change_notes = [], [], []
    OFFLINE = os.environ.get("VERIFY_OFFLINE") == "1"
    for suf, yr, cyc, var in CYCLES:
        htm_url = CDC % (yr, "MCQ_%s.htm" % suf)
        xpt_url = CDC % (yr, "MCQ_%s.XPT" % suf)
        xpt_name = "MCQ_%s.XPT" % suf
        htm_cache = os.path.join(RAW, "MCQ_%s.htm" % suf)

        if OFFLINE and os.path.exists(htm_cache):
            t = open(htm_cache, encoding="utf-8").read()
        else:
            body, status, _ = get(htm_url)
            if body is None:
                print("HTML FAIL", cyc, status, flush=True)
                continue
            t = body.decode("utf-8", errors="replace")
            with open(htm_cache, "w", encoding="utf-8") as f:
                f.write(t)

        seg = section_for(t, var)
        codes = parse_codes(seg)
        ra_code = next((c for c, l, _, _ in codes
                        if re.search(r"rheumatoid", l, re.I)), None)
        oa_code = next((c for c, l, _, _ in codes
                        if re.search(r"osteoarthritis|degenerative", l, re.I)), None)
        ra_cnt = next((n for c, l, n, _ in codes
                       if re.search(r"rheumatoid", l, re.I)), None)
        oa_cnt = next((n for c, l, n, _ in codes
                       if re.search(r"osteoarthritis|degenerative", l, re.I)), None)
        rows.append({
            "cycle": cyc, "suffix": suf, "official_htm_url": htm_url,
            "ra_type_var": var,
            "sas_label": meta_of(seg, "SAS Label:"),
            "english_text": meta_of(seg, "English Text:"),
            "target": meta_of(seg, "Target:"),
            "RA_code": ra_code, "OA_code": oa_code,
            "official_RA_count": ra_cnt, "official_OA_count": oa_cnt,
            "all_codes": json.dumps(codes, ensure_ascii=False),
        })

        # 变更说明原文（如果本周期文档里出现）
        flat_all = flatten(t)
        for m in re.finditer(r"Response categories have changed[^|]{0,180}", flat_all, re.I):
            change_notes.append({"cycle": cyc, "note_raw": m.group(0).strip()})
        for m in re.finditer(r"Discontinued Questions:\s*\|([^|]{1,60})", flat_all, re.I):
            change_notes.append({"cycle": cyc, "note_raw": "Discontinued: " + m.group(1).strip()})

        # XPT 逐字节比对（离线模式复用上一轮已确认的 IDENTICAL 结果）
        if OFFLINE:
            continue
        lb = open(os.path.join(LOCAL, xpt_name), "rb").read()
        rb, st2, hd = get(xpt_url)
        if rb is None:
            md5rows.append({"cycle": cyc, "file": xpt_name, "local_bytes": len(lb),
                            "official_bytes": None, "match": "DOWNLOAD_FAIL",
                            "detail": str(st2)[:110]})
        else:
            lm, rm = hashlib.md5(lb).hexdigest(), hashlib.md5(rb).hexdigest()
            md5rows.append({
                "cycle": cyc, "file": xpt_name,
                "local_bytes": len(lb), "official_bytes": len(rb),
                "local_md5": lm, "official_md5": rm,
                "match": "IDENTICAL" if (lm == rm and len(lb) == len(rb)) else "DIFFERENT",
                "official_url": xpt_url,
                "detail": "",
            })
            # 若不一致则保留官方副本供排查
            if lm != rm:
                with open(os.path.join(RAW, "official_" + xpt_name), "wb") as f:
                    f.write(rb)
        print("%-10s var=%-7s RA_code=%-4s OA_code=%-4s RA_n=%-5s OA_n=%-5s | XPT %s" %
              (cyc, var, ra_code, oa_code, ra_cnt, oa_cnt,
               md5rows[-1]["match"]), flush=True)
        time.sleep(0.25)

    pd.DataFrame(rows).to_csv(os.path.join(BASE, "verify_cdc_codebook_official.tsv"),
                              sep="\t", index=False)
    if not OFFLINE:
        pd.DataFrame(md5rows).to_csv(
            os.path.join(BASE, "verify_xpt_md5_comparison.tsv"),
            sep="\t", index=False)
    else:
        # 离线重解析不覆盖上一轮已确认的 MD5 证据，读入供 JSON 汇总
        p = os.path.join(BASE, "verify_xpt_md5_comparison.tsv")
        if os.path.exists(p):
            md5rows = pd.read_csv(p, sep="\t").to_dict("records")
    pd.DataFrame(change_notes).drop_duplicates().to_csv(
        os.path.join(BASE, "verify_cdc_change_notes.tsv"), sep="\t", index=False)

    with open(os.path.join(BASE, "verify_cdc_raw_summary.json"), "w",
              encoding="utf-8") as f:
        json.dump({"source": "CDC official codebook HTML + XPT, downloaded raw",
                   "date": "2026-11-07", "cycles": rows, "md5": md5rows,
                   "change_notes": change_notes}, f, ensure_ascii=False, indent=2)
    print("\nDONE | codebooks=%d | xpt=%d | notes=%d" %
          (len(rows), len(md5rows), len(change_notes)))


if __name__ == "__main__":
    main()
