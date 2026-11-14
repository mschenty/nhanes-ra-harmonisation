#!/usr/bin/env python3
"""
NHANES 数据下载脚本（类风湿关节炎研究用）——修正版
正确 URL 格式：
  https://wwwn.cdc.gov/Nchs/Data/Nhanes/Public/{起始年}/DataFiles/{组件}_{后缀}.XPT
下载 2003-2018 共 8 个 cycle 的关键数据文件。
"""
import os
import time
import urllib.request

# cycle -> (起始年, 后缀字母)
CYCLES = {
    "2003-2004": ("2003", "C"),
    "2005-2006": ("2005", "D"),
    "2007-2008": ("2007", "E"),
    "2009-2010": ("2009", "F"),
    "2011-2012": ("2011", "G"),
    "2013-2014": ("2013", "H"),
    "2015-2016": ("2015", "I"),
    "2017-2018": ("2017", "J"),
}

# 需要下载的文件（组件 -> 说明）
# MCQ=医疗状况问卷(RA诊断) DEMO=人口学 BIOPRO=生化 CRP/白蛋白 CBC=血常规
# BMX=体测 BMI/腰围 SMQ=吸烟 ALQ=饮酒 DIQ=糖尿病 GLU=血糖 HDL=高密度脂蛋白 TRIGLY=甘油三酯
COMPONENTS = ["MCQ", "DEMO", "BIOPRO", "CBC", "BMX", "SMQ", "ALQ", "DIQ", "GLU", "HDL", "TRIGLY"]

OUT_DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "data")
os.makedirs(OUT_DIR, exist_ok=True)

def download(url, dest):
    if os.path.exists(dest) and os.path.getsize(dest) > 50000:
        print(f"  [跳过] 已存在 {os.path.basename(dest)}")
        return True
    try:
        req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"})
        with urllib.request.urlopen(req, timeout=60) as r:
            data = r.read()
        # 校验是否为真实 SAS XPT 文件（文件头以 HEADER RECORD 开头）
        if not data.startswith(b"HEADER RECORD"):
            print(f"  失败: 非 XPT 数据（可能是404页面）{os.path.basename(dest)}")
            return False
        with open(dest, "wb") as f:
            f.write(data)
        print(f"  OK {os.path.basename(dest)} ({len(data):,} bytes)")
        return True
    except Exception as e:
        print(f"  失败: {e} | {os.path.basename(dest)}")
        return False

total_ok = 0
total_fail = 0
for cycle, (year, suffix) in CYCLES.items():
    print(f"\n=== {cycle} (起始年 {year}, 后缀 {suffix}) ===")
    for comp in COMPONENTS:
        fname = f"{comp}_{suffix}.XPT"
        url = f"https://wwwn.cdc.gov/Nchs/Data/Nhanes/Public/{year}/DataFiles/{fname}"
        dest = os.path.join(OUT_DIR, fname)
        if download(url, dest):
            total_ok += 1
        else:
            total_fail += 1
        time.sleep(0.3)

print(f"\n完成：成功 {total_ok}，失败 {total_fail}")
