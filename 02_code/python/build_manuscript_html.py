# -*- coding: utf-8 -*-
"""[ARCHIVED 2026-12-25] Historical Markdown-to-HTML build script from an earlier manuscript workflow. Its hard-coded paths, old subtitle and figure-count strings are retained as development provenance and do not describe the current MRM/Manuscript.docx submission version; this script is not part of the data-analysis reproduction chain.

Stage 2 (doc-formatter)：把定稿的中/英文论文 Markdown 转成单个完整 HTML。

复用本项目既有版式契约（cover / TOC / report-body 三节 + design-token 变量化），
但不使用业务报告的「执行摘要」，改为论文专用的「稿件信息」块。
用法：
  python build_manuscript_html.py --lang zh
  python build_manuscript_html.py --lang en
"""
import argparse
import html
import io
import json
import os
import re

BASE = r"D:/WorkBuddy/2026-11-04-16-41-34"
MS = os.path.join(BASE, "RA_MR", "manuscript")

CONF = {
    "zh": {
        "src": os.path.join(MS, "manuscript_zh.md"),
        "root": os.path.join(BASE, "output", "manuscript-zh"),
        "out": "formatted-NHANES_RA定义协调_中文论文.html",
        "lang": "zh-CN",
        "kicker": "方法学论文 · 中文稿 · 投稿前版本",
        "sub": "2011 年响应类别变更、跨周期错分规模与效应量后果",
        "toc_title": "目录",
        "summary_heading": "稿件信息",
        "note": (
            "本文定位为方法学补充：提供经官方材料核验的逐周期编码映射、可复用的协调流程与最小报告清单，"
            "并量化替代定义对患病率与效应估计的影响。全文不指称任何已发表研究的定义有误或结论不可靠；"
            "2011 年变更是 CDC 有记录的问卷设计调整，不是数据错误。"
        ),
        "summary": [
            "稿件类型：方法学 / 数据可复现性研究。数据源：CDC/NCHS NHANES 2003—2018 八个周期公开文件，无湿实验。",
            "核心结果：harmonised 定义加权 RA 患病率 3.98%；跨周期统一取 ==2 为 6.16%、统一取 ==1 为 8.88%。"
            "log2(SII) 每翻倍 OR 由 1.100（P = 0.022）移向 1.035（P = 0.308）；八个周期均有 CBC 数据，回归样本 36,662 人。",
            "图表：7 张论文图（Figure 1–7）加图文摘要，均提供矢量 PDF、300 dpi PNG 与 600 dpi LZW TIFF，见 publication/figures_manuscript/。",
            "配套材料：编号参考文献表、可粘贴方法学段落、Europe PMC 检索式与真实命中数清单、BibTeX，均见 RA_MR/manuscript/。",
        ],
        "genre_reason": "学术期刊论文中文稿；复用项目既有 cover/TOC/body 三节版式契约",
    },
    "en": {
        "src": os.path.join(MS, "manuscript_en.md"),
        "root": os.path.join(BASE, "output", "manuscript-en"),
        "out": "formatted-NHANES_RA_harmonisation_English_manuscript.html",
        "lang": "en",
        "kicker": "Methods article - English manuscript - pre-submission version",
        "sub": "The 2011 response-category change, its misclassification burden, and consequences for effect estimates",
        "toc_title": "Contents",
        "summary_heading": "Manuscript information",
        "note": (
            "This is a methodological supplement: a verified cycle-specific crosswalk, a reusable harmonisation "
            "procedure and a minimum reporting set, together with a quantified account of how alternative "
            "definitions change prevalence and association estimates. It does not claim that any published "
            "study used an incorrect definition or reached an incorrect conclusion. The 2011 change is a "
            "documented NCHS questionnaire revision, not a data error."
        ),
        "summary": [
            "Article type: methods / data-reproducibility study. Data: public-use NHANES 2003-2018 files (eight cycles); no wet-laboratory work.",
            "Key result: weighted RA prevalence 3.98% under the harmonised definition versus 6.16% (pooled ==2) and 8.88% (pooled ==1); the OR per doubling of SII moved from 1.100 (P = 0.022) to 1.035 (P = 0.308). All eight cycles contribute CBC data; regression n = 36,662.",
            "Figures: seven manuscript figures (Figure 1-7) plus a graphical abstract, each supplied as vector PDF, 300 dpi PNG and 600 dpi LZW TIFF (publication/figures_manuscript/).",
            "Supplementary material: numbered reference list, ready-to-paste methods paragraphs, Europe PMC queries with real hit counts, and BibTeX (RA_MR/manuscript/).",
        ],
        "genre_reason": "Academic journal manuscript in English; reuses the project's cover/TOC/body layout contract",
    },
}


def inline(s):
    s = html.escape(s, quote=False)
    s = re.sub(r"`([^`]+)`", r"<code>\1</code>", s)
    s = re.sub(r"\*\*([^*]+)\*\*", r"<strong>\1</strong>", s)
    s = re.sub(r"(?<!\*)\*([^*]+)\*(?!\*)", r"<em>\1</em>", s)
    return s


def is_sep(line):
    return bool(re.match(r"^\s*\|?[\s:\-|]+\|[\s:\-|]*$", line)) and "-" in line


def table_cells(line):
    t = line.strip()
    if t.startswith("|"):
        t = t[1:]
    if t.endswith("|"):
        t = t[:-1]
    return [c.strip() for c in t.split("|")]


def convert(md):
    lines = md.split("\n")
    out, toc = [], []
    i, n = 0, len(lines)
    sec = 0
    title = ""
    while i < n:
        ln = lines[i].rstrip()
        s = ln.strip()
        if not s:
            i += 1
            continue
        if s.startswith("# "):
            title = s[2:].strip()
            i += 1
            continue
        if s.startswith("```"):
            i += 1
            buf = []
            while i < n and not lines[i].strip().startswith("```"):
                buf.append(lines[i].rstrip())
                i += 1
            i += 1
            out.append('<pre class="code-block"><code>%s</code></pre>' %
                       html.escape("\n".join(buf), quote=False))
            continue
        if s.startswith("<!--"):
            i += 1
            continue
        if s.startswith("## ") or s.startswith("### "):
            level = 1 if s.startswith("## ") else 2
            text = s.lstrip("#").strip()
            sec += 1
            sid = "section-%d" % sec
            tag = "h1" if level == 1 else "h2"
            out.append('<%s id="%s">%s</%s>' % (tag, sid, inline(text), tag))
            toc.append((level, text, sid))
            i += 1
            continue
        if re.match(r"^-{3,}$", s):
            out.append('<hr class="divider">')
            i += 1
            continue
        if s.startswith("> "):
            buf = []
            while i < n and lines[i].strip().startswith("> "):
                buf.append(lines[i].strip()[2:])
                i += 1
            out.append('<p class="callout">%s</p>' % inline(" ".join(buf)))
            continue
        if s.startswith("|") and i + 1 < n and is_sep(lines[i + 1]):
            head = table_cells(s)
            i += 2
            rows = []
            while i < n and lines[i].strip().startswith("|"):
                rows.append(table_cells(lines[i]))
                i += 1
            out.append('<table class="data-table">')
            out.append("<thead><tr>" + "".join("<th>%s</th>" % inline(c) for c in head) + "</tr></thead>")
            out.append("<tbody>")
            for r in rows:
                r = (r + [""] * len(head))[: len(head)]
                out.append("<tr>" + "".join("<td>%s</td>" % inline(c) for c in r) + "</tr>")
            out.append("</tbody></table>")
            continue
        if re.match(r"^(\d+\.|-)\s+", s):
            ordered = bool(re.match(r"^\d+\.\s+", s))
            items = []
            while i < n and re.match(r"^(\d+\.|-)\s+", lines[i].strip()):
                t = re.sub(r"^(\d+\.|-)\s+", "", lines[i].strip())
                items.append(t)
                i += 1
            tag = "ol" if ordered else "ul"
            out.append("<%s class=\"body-list\">%s</%s>" %
                       (tag, "".join("<li>%s</li>" % inline(t) for t in items), tag))
            continue
        buf = [s]
        i += 1
        while i < n and lines[i].strip() and not re.match(
                r"^(#|>|\||-{3,}|```|\d+\.\s|-\s|<)", lines[i].strip()):
            buf.append(lines[i].strip())
            i += 1
        out.append('<p class="body-p">%s</p>' % inline(" ".join(buf)))
    return title, out, toc


def build_toc(toc, conf):
    parts = ['<nav class="doc-toc" aria-label="Table of contents">',
             '<p class="toc-title">%s</p>' % conf["toc_title"]]
    if conf.get("toc_sub"):
        parts.append('<p class="toc-sub">%s</p>' % conf["toc_sub"])
    parts.append('<ol class="toc-list">')
    state = None
    for level, text, sid in toc:
        if level == 1:
            if state == "sub_open":
                parts.append("</ol></li>")
            elif state == "top_open":
                parts.append("</li>")
            parts.append('<li><a href="#%s">%s</a>' % (sid, inline(text)))
            state = "top_open"
        else:
            if state != "sub_open":
                parts.append("<ol>")
                state = "sub_open"
            parts.append('<li><a href="#%s">%s</a></li>' % (sid, inline(text)))
    if state == "sub_open":
        parts.append("</ol></li>")
    elif state == "top_open":
        parts.append("</li>")
    parts.append("</ol></nav>")
    return "\n".join(parts)


CSS = """
@page {
  @bottom-center { content: counter(page); }
  @top-right { content: "NHANES RA harmonisation - manuscript"; }
}
@page cover {
  @bottom-center { content: none; }
  @top-right { content: none; }
}
section[role="cover"] { page: cover; }

:root {
  --primary: #1F4E79;
  --accent: #2E6B8A;
  --text: #1A1A1A;
  --muted: #5A5A5A;
  --border: #C9D3DC;
  --soft: #F2F6FA;
  --callout: #EDF4FA;
}
body {
  font-family: "SimSun", "宋体", serif;
  font-size: 12pt;
  line-height: 1.65;
  color: var(--text);
  background: #FFFFFF;
}
.cover { padding: 4.6cm 2.5cm 2.5cm 2.5cm; min-height: 22cm; }
.cover-kicker {
  font-family: "SimHei", "黑体", sans-serif;
  font-size: 12pt; color: var(--accent);
  letter-spacing: 0.10em; margin-bottom: 1.0cm; text-indent: 0;
}
.cover-title {
  font-family: "SimHei", "黑体", sans-serif;
  font-size: 22pt; font-weight: bold; color: var(--primary);
  line-height: 1.4; margin-bottom: 0.7cm; text-indent: 0;
}
.cover-sub {
  font-size: 12.5pt; color: var(--muted);
  margin-bottom: 1.8cm; text-indent: 0; line-height: 1.6;
}
.cover-meta {
  font-size: 10.5pt; color: var(--muted); line-height: 1.9;
  text-indent: 0; border-top: 1px solid var(--border); padding-top: 0.6cm;
}
.cover-note {
  font-size: 10pt; color: var(--muted); line-height: 1.7;
  text-indent: 0; margin-top: 0.8cm;
}
.doc-toc { padding: 1.2cm 2.5cm; }
.toc-title {
  font-family: "SimHei", "黑体", sans-serif;
  font-size: 18pt; font-weight: bold; color: var(--primary);
  text-indent: 0; margin-bottom: 0.2cm;
}
.toc-sub {
  font-size: 11pt; color: var(--muted); text-indent: 0; margin-bottom: 0.7cm;
}
.toc-list, .toc-list ol, .toc-list ul {
  list-style: none; list-style-type: none; padding-left: 0.4cm;
}
.toc-list li { font-size: 11.5pt; margin-bottom: 0.22cm; text-indent: 0; }
.toc-list ol li { font-size: 10.5pt; color: var(--muted); padding-left: 0.6cm; }
.toc-list a { color: var(--text); text-decoration: none; }
.manuscript-info {
  background: var(--soft); border-left: 4px solid var(--primary);
  padding: 0.35cm 0.5cm; margin: 0.3cm 0 0.8cm 0;
}
.summary-heading {
  font-family: "SimHei", "黑体", sans-serif;
  font-size: 13pt; color: var(--primary);
  text-indent: 0; margin-bottom: 0.2cm;
}
.summary-line {
  font-size: 10.5pt; line-height: 1.6;
  text-indent: 0; margin-bottom: 0.15cm;
}
.report-body { padding: 0.4cm 2.5cm 2.0cm 2.5cm; }
h1 {
  font-family: "SimHei", "黑体", sans-serif;
  font-size: 16pt; font-weight: bold; color: var(--primary);
  margin-top: 0.9cm; margin-bottom: 0.35cm;
  border-bottom: 1.5px solid var(--primary);
  padding-bottom: 0.15cm; text-indent: 0;
}
h2 {
  font-family: "SimHei", "黑体", sans-serif;
  font-size: 13pt; font-weight: bold; color: var(--accent);
  margin-top: 0.6cm; margin-bottom: 0.25cm; text-indent: 0;
}
.body-p {
  font-family: "SimSun", "宋体", serif;
  font-size: 11.5pt; line-height: 1.62;
  text-indent: 2em; margin-bottom: 0.24cm; text-align: justify;
}
.body-list { margin: 0.2cm 0 0.4cm 1.0cm; padding-left: 0.4cm; }
.body-list li { font-size: 11.5pt; line-height: 1.6; margin-bottom: 0.15cm; text-indent: 0; }
.callout {
  font-size: 11pt; line-height: 1.6;
  background: var(--callout); border-left: 3px solid var(--accent);
  padding: 0.3cm 0.4cm; margin: 0.3cm 0 0.45cm 0; text-indent: 0;
}
.code-block {
  font-family: "Consolas", monospace; font-size: 9.5pt;
  background: #F5F7F9; border: 0.5px solid var(--border);
  padding: 0.3cm 0.4cm; margin: 0.3cm 0 0.45cm 0;
  white-space: pre-wrap; line-height: 1.45; text-indent: 0;
}
.data-table {
  width: 100%; border-collapse: collapse;
  margin: 0.35cm 0 0.5cm 0; font-size: 9.5pt;
}
.data-table th {
  background: var(--primary); color: #FFFFFF;
  font-family: "SimHei", "黑体", sans-serif; font-weight: bold;
  padding: 0.16cm 0.22cm; border: 0.5px solid var(--border);
  text-align: left; text-indent: 0;
}
.data-table td {
  padding: 0.14cm 0.22cm; border: 0.5px solid var(--border);
  vertical-align: top; line-height: 1.5; text-indent: 0;
}
.data-table tr:nth-child(even) td { background: var(--soft); }
.divider { border: none; border-top: 0.5px solid var(--border); margin: 0.5cm 0; }
code { font-family: "Consolas", monospace; font-size: 9.5pt; color: var(--primary); }
strong { font-weight: bold; }
"""


def tokenize_css(css):
    idx = css.find(":root")
    if idx < 0:
        return css
    end = css.find("}", idx) + 1
    head, root, rest = css[:idx], css[idx:end], css[end:]
    extra = {}

    def fs_repl(m):
        val = m.group(1)
        key = "--fs-body" if val == "12pt" else "--fs-v" + val.replace(".", "_").replace("pt", "")
        extra[key] = val
        return "font-size: var(%s)" % key

    rest = re.sub(r"font-size:\s*([0-9.]+pt)", fs_repl, rest)
    rest = rest.replace('font-family: "SimSun", "宋体", serif', "font-family: var(--ff-body)")
    rest = rest.replace('font-family: "SimHei", "黑体", sans-serif', "font-family: var(--ff-heading)")
    rest = rest.replace('font-family: "Consolas", monospace', "font-family: var(--ff-code)")
    rest = rest.replace("background: #FFFFFF", "background: var(--color-bg)")
    rest = rest.replace("color: #FFFFFF", "color: var(--color-inverse)")
    rest = rest.replace("background: #F5F7F9", "background: var(--color-code-bg)")
    base = ('  --fs-body: 12pt;\n'
            '  --color-text: #1A1A1A;\n'
            '  --ff-body: "SimSun", "宋体", serif;\n'
            '  --ff-heading: "SimHei", "黑体", sans-serif;\n'
            '  --ff-code: "Consolas", monospace;\n'
            '  --color-bg: #FFFFFF;\n'
            '  --color-inverse: #FFFFFF;\n'
            '  --color-code-bg: #F5F7F9;\n')
    for k, v in extra.items():
        if k != "--fs-body":
            base += "  %s: %s;\n" % (k, v)
    root = root[:-1] + "\n" + base + "}"
    return head + root + rest


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--lang", choices=["zh", "en"], required=True)
    a = ap.parse_args()
    conf = CONF[a.lang]
    os.makedirs(os.path.join(conf["root"], "stage2"), exist_ok=True)
    out = os.path.join(conf["root"], "stage2", conf["out"])
    tok = os.path.join(conf["root"], "stage2", "design_tokens.json")

    md = io.open(conf["src"], encoding="utf-8").read()
    title, body, toc = convert(md)
    toc_html = build_toc(toc, conf)
    css = tokenize_css(CSS)

    # v3 (reviewer round 2, comment #11): a submission manuscript must not
    # carry a version stamp, a repeated subtitle, internal paths, a list of
    # companion files, or a "pre-submission" kicker on its first page. The
    # static table of contents is removed too: its page numbers were all
    # placeholders ("1") and cannot be updated reliably by an HTML->DOCX
    # converter. Journals that require a TOC can generate one from Word's
    # automatic TOC field at the proofing stage. All of those items remain in
    # the project README / submission memorandum instead.
    doc = ["<!DOCTYPE html>", '<html lang="%s">' % conf["lang"], "<head>",
           '<meta charset="UTF-8">',
           '<meta name="docx-page-size" content="A4">',
           "<title>%s</title>" % html.escape(title),
           "<style>" + css + "</style>", "</head>", "<body>",
           '<section role="cover" class="cover">',
           '<p class="cover-title" style="text-align: left;">%s</p>' % html.escape(title),
           "</section>",
           '<section class="report-body" data-page-restart="1">']
    doc.extend(body)
    doc.extend(["</section>", "</body>", "</html>"])
    io.open(out, "w", encoding="utf-8").write("\n".join(doc))

    tokens = {
        "genre": "academic-manuscript",
        "template": "manuscript.html",
        "theme": "business-modern",
        "typography": {
            "bodyFont": "SimSun", "bodySize": "12pt", "headingFont": "SimHei",
            "bodyIndent": "2em", "lineHeight": 1.62
        },
        "color": {
            "primary": "#1F4E79", "accent": "#2E6B8A",
            "soft": "#F2F6FA", "callout": "#EDF4FA", "border": "#C9D3DC"
        },
        "page": {"size": "A4", "cover": True, "toc": False, "pageNumberRestart": 1},
        "route": "html-template",
        "reason": conf["genre_reason"],
    }
    io.open(tok, "w", encoding="utf-8").write(json.dumps(tokens, ensure_ascii=False, indent=2))
    print("HTML:", out)
    print("sections:", len(toc), "| h1:", sum(1 for l, _, _ in toc if l == 1),
          "| h2:", sum(1 for l, _, _ in toc if l == 2))
    print("tables:", "\n".join(body).count('<table class="data-table">'),
          "| bytes:", os.path.getsize(out))


if __name__ == "__main__":
    main()
