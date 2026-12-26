# -*- coding: utf-8 -*-
"""[ARCHIVED 2026-12-25] Historical Markdown renumbering workflow only; not part of the current data-analysis reproduction chain. The [21-25] example below describes the pre-renumbering historical draft, not the current MRM manuscript. Authoritative current outputs are in 07_supplement/.

把两份稿件从「主题分组编号」改为严格的 Vancouver 首次出现顺序编号。

背景：references_final.md 按 (a)–(i) 主题分组编号，正文首次出现的却是 [21-25]。
多数 1 区期刊要求参考文献按正文首次引用顺序编号。两稿首次出现顺序已验证完全一致，
故可用同一套 old→new 映射，保证中英文编号仍一一对应。

输出：
  就地更新 manuscript_zh.md / manuscript_en.md
  生成 references_vancouver.md（重编号后的干净投稿版文献表）
  生成 reference_numbering_map.tsv（old→new 对照）
  更新 citation_key_map.txt（R-ID → new number）
"""
import io
import os
import re

HERE = os.path.dirname(os.path.abspath(__file__))
ZH = os.path.join(HERE, "manuscript_zh.md")
EN = os.path.join(HERE, "manuscript_en.md")


def split_doc(path):
    t = io.open(path, encoding="utf-8").read()
    m = re.search(r"^##\s*(?:参考文献|References)\s*$", t, flags=re.M)
    if not m:
        raise SystemExit("%s: reference heading not found" % path)
    return t[:m.start()], t[m.start():]


def expand(mark):
    nums = []
    for p in mark.split(","):
        if "-" in p:
            a, b = p.split("-")
            nums.extend(range(int(a), int(b) + 1))
        else:
            nums.append(int(p))
    return nums


def compress(nums):
    nums = sorted(set(nums))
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


def first_appearance(body):
    seq = []
    for mark in re.findall(r"\[([0-9][0-9,\-]*)\]", body):
        seq.extend(expand(mark))
    order = []
    for n in seq:
        if n not in order:
            order.append(n)
    return order


def main():
    zh_body, zh_tail = split_doc(ZH)
    en_body, en_tail = split_doc(EN)
    a, b = first_appearance(zh_body), first_appearance(en_body)
    if a != b:
        raise SystemExit("First-appearance order differs between manuscripts; aborting.")
    if sorted(a) != list(range(1, 46)):
        raise SystemExit("Expected all 45 numbers in text, got %d" % len(a))
    old2new = {old: i + 1 for i, old in enumerate(a)}
    new2old = {v: k for k, v in old2new.items()}
    print("first-appearance order (old numbers):", a)
    print("old2new sample:", [(k, old2new[k]) for k in a[:8]])

    # 干净的旧版文献条目（按旧编号索引）
    old_lines = {}
    for ln in zh_tail.splitlines():
        m = re.match(r"^(\d+)\.\s+(\S.*)$", ln.strip())
        if m:
            old_lines[int(m.group(1))] = m.group(2)
    if len(old_lines) != 45:
        raise SystemExit("Expected 45 reference lines, got %d" % len(old_lines))

    new_lines = ["%d. %s" % (i, old_lines[new2old[i]]) for i in range(1, 46)]
    io.open(os.path.join(HERE, "references_vancouver.md"), "w", encoding="utf-8").write(
        "# 参考文献（严格 Vancouver 首次出现顺序）\n\n"
        "本表与 `references_final.md` 的 45 条来源一一对应，仅按正文首次引用顺序重排；"
        "中英文稿件使用同一套编号。内注记（R-ID、核验备注）保留在 `references_final.md`。\n\n"
        + "\n".join(new_lines) + "\n")

    for path, body, tail in ((ZH, zh_body, zh_tail), (EN, en_body, en_tail)):
        new_body = re.sub(r"\[([0-9][0-9,\-]*)\]",
                          lambda m: compress([old2new[n] for n in expand(m.group(1))]),
                          body)
        heading = re.match(r"^##\s*(?:参考文献|References)\s*$", tail, flags=re.M).group(0)
        out = new_body + heading + "\n\n" + "\n".join(new_lines) + "\n"
        io.open(path, "w", encoding="utf-8").write(out)
        print("%s: %d citation markers renumbered, %d refs, %d bytes"
              % (os.path.basename(path),
                 len(re.findall(r"\[[0-9][0-9,\-]*\]", new_body)),
                 len(new_lines), len(out.encode("utf-8"))))

    with io.open(os.path.join(HERE, "reference_numbering_map.tsv"), "w", encoding="utf-8") as f:
        f.write("old_number\tnew_number\tfirst_appearance_rank\n")
        for old in range(1, 46):
            f.write("%d\t%d\t%d\n" % (old, old2new[old], a.index(old) + 1))

    # 另存最终编号映射；保留 citation_key_map.txt 原样，以免破坏 apply_references.py 的复现链
    km = os.path.join(HERE, "citation_key_map.txt")
    out = []
    for ln in io.open(km, encoding="utf-8").read().splitlines():
        m = re.match(r"^([A-Z][A-Z0-9_]*)=([0-9,\-]+)$", ln.strip())
        if m:
            out.append("%s=%s" % (m.group(1),
                                  ",".join(str(old2new[int(n)]) for n in m.group(2).split(","))))
        elif ln.strip():
            out.append(ln)
    io.open(os.path.join(HERE, "citation_key_map_vancouver.txt"), "w",
            encoding="utf-8").write("\n".join(out) + "\n")
    print("wrote references_vancouver.md, reference_numbering_map.tsv, citation_key_map_vancouver.txt")


if __name__ == "__main__":
    main()
