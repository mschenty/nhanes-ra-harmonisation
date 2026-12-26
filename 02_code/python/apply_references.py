# -*- coding: utf-8 -*-
"""[ARCHIVED 2026-12-25] Historical Markdown citation workflow only; not part of the current data-analysis reproduction chain. The authoritative current reference outputs are in 07_supplement/ and are aligned to MRM/Manuscript.docx.

把 citation_insertion_map.md 的 KEY=NUM 映射套用到两份稿件，并注入编号文献表。

输入：
  citation_insertion_map.md  （含 ``` 包裹的 KEY=NUM 代码块）
  references_final.md        （PART A 的编号条目，形如 "1. Author ..."）
输出：
  就地更新 manuscript_zh.md / manuscript_en.md
"""
import io
import os
import re

HERE = os.path.dirname(os.path.abspath(__file__))
MAP = os.path.join(HERE, "citation_key_map.txt")
REFS = os.path.join(HERE, "references_final.md")
TARGETS = [os.path.join(HERE, "manuscript_zh.md"),
           os.path.join(HERE, "manuscript_en.md")]


def load_mapping():
    txt = io.open(MAP, encoding="utf-8").read()
    mapping = {}
    for line in txt.splitlines():
        m = re.match(r"^\s*([A-Z][A-Z0-9_]*)=([0-9,\-]+)\s*$", line)
        if m:
            mapping[m.group(1)] = m.group(2)
    if not mapping:
        raise SystemExit("No KEY=NUM lines found in citation_insertion_map.md")
    return mapping


def clean_ref_line(ln):
    """去掉内部工作标记（R-ID、@misc、审阅备注），保留可直接投稿的文献条目。"""
    # 编号之后的所有内部注记都挂在 **R-ID:** 处或其后
    pos = ln.find("**R-ID:")
    if pos > 0:
        ln = ln[:pos]
    ln = re.sub(r"\*\*Important:\*\*.*$", "", ln)
    ln = re.sub(r"\[@misc\]\s*$", "", ln)
    ln = ln.replace("**PMID/DOI:**", "PMID/DOI:")
    ln = re.sub(r"\s+", " ", ln).strip()
    if not ln.endswith("."):
        ln += "."
    return ln


def load_numbered_refs():
    txt = io.open(REFS, encoding="utf-8").read()
    # 只取 PART A 的编号条目；截掉 Notes / 速查表 / 附录，避免把 "1. **R19 ...**" 误收
    cut = re.search(r"^##\s*(?:PART B|已核验但正文未引用|Verified but not cited|Notes|Number )",
                    txt, flags=re.M | re.I)
    scope = txt[:cut.start()] if cut else txt
    lines = [clean_ref_line(ln.rstrip()) for ln in scope.splitlines()
             if re.match(r"^\d+\.\s+\S", ln.strip())]
    if len(lines) < 20:
        raise SystemExit("Only %d numbered reference lines found - check references_final.md format"
                         % len(lines))
    return lines


def expand(token_body, mapping):
    keys = [k.strip() for k in token_body.split(",") if k.strip()]
    nums = []
    for k in keys:
        if k not in mapping:
            raise SystemExit("Missing mapping for %s" % k)
        for part in mapping[k].split(","):
            nums.append(int(part))
    nums = sorted(set(nums))
    # 三个及以上连续编号压成范围，例如 [21,22,23,24,25] -> [21-25]
    parts, i = [], 0
    while i < len(nums):
        j = i
        while j + 1 < len(nums) and nums[j + 1] == nums[j] + 1:
            j += 1
        if j - i >= 2:
            parts.append("%d-%d" % (nums[i], nums[j]))
        else:
            parts.extend(str(n) for n in nums[i:j + 1])
        i = j + 1
    return "[" + ",".join(parts) + "]"


def main():
    mapping = load_mapping()
    refs = load_numbered_refs()
    print("mapping keys:", len(mapping), "| numbered refs:", len(refs))

    for path in TARGETS:
        txt = io.open(path, encoding="utf-8").read()
        tokens = re.findall(r"\{\{([^}]+)\}\}", txt)
        missing = sorted({k.strip() for t in tokens for k in t.split(",")
                          if k.strip() and k.strip() not in mapping})
        if missing:
            raise SystemExit("%s has unmapped keys: %s" % (os.path.basename(path), missing))
        txt = re.sub(r"\{\{([^}]+)\}\}", lambda m: expand(m.group(1), mapping), txt)

        ref_block = "\n".join(refs)
        if "<!-- REFERENCES_PLACEHOLDER -->" in txt:
            txt = txt.replace("<!-- REFERENCES_PLACEHOLDER -->", ref_block)
        else:
            raise SystemExit("%s: reference placeholder already consumed" % path)
        io.open(path, "w", encoding="utf-8").write(txt)
        cites = re.findall(r"\[\d+(?:,\d+)*\]", txt)
        print("%s: %d citation markers resolved, %d in-text citations, %d refs, %d bytes"
              % (os.path.basename(path), len(tokens), len(cites), len(refs), len(txt.encode("utf-8"))))


if __name__ == "__main__":
    main()
