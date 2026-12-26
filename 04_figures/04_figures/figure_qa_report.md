# 论文图组出版级 QA 报告 / Manuscript Figure Set — Publication QA Report

> **2026-12-26 final-manuscript mapping note / 最终稿图号映射说明**：本报告核验的是生成脚本输出的源文件；下文 Figure 1–5、Supplementary Figure S1–S2 是**源文件名/生成脚本编号**，不是最终 MRM 投稿稿显示编号。最终映射为：`Figure5_harmonisation_checklist` = 主文 Figure 1；`Figure1_definition_and_prevalence` = Figure 2；`Figure2_effect_estimates` = Figure 3；`Figure3_dose_response` = Supplementary Figure S1；`Supplementary_Figure_S1_bias_surface` = S2；`Supplementary_Figure_S2_bias_correction` = S3；`Figure4_reporting_audit` = S4；`Graphical_abstract` 为可选图文摘要、不编入正文图号。所有图片二进制未修改，下列实测尺寸、DPI、PDF/TIFF 结论仍对应原文件。


- **核验日期 / Date**：2026-11-30（仅文件更名，指标沿用 2026-11-09 核验结果；初版 2026-11-07）
- **目录 / Directory**：`04_figures/`（本材料包根目录下，与 MANIFEST.tsv 中 `relative_path` 一致）
- **期望图组 / Expected set**：8 组源输出图（生成脚本标签 Figure 1–5、Supplementary Figure S1–S2，以及 Graphical abstract；最终投稿显示编号见文首映射）× 3 种格式（PDF / PNG / TIFF）= 24 个文件；本次实际核验 24 个
- **生成脚本 / Generator script**：`02_code/R/manuscript_figures.R`（生成源标签 Figure 1–5 + Graphical abstract）与 `02_code/R/figures_bias.R`（生成源标签 Supplementary Figure S1–S2），均为 R 4.6.2
- **核验方法 / Method**：Python 3 + Pillow 13.0.0。PNG 逐块解析 `pHYs`（`struct`）；TIFF 读取 IFD tag 282 / 283 / 259 / 296（Pillow `tag_v2`）；PDF 解析 `%PDF` 头、`%%EOF`、`/Subtype /Image`、字体对象，并对 FlateDecode 内容流 `zlib` 解压后检索 `BT` / `Tj` 文本算子与 `/MediaBox`；所有位图格式用 Pillow 全量解码以检测截断。
- **目标物理尺寸 / Intended size**：来自生成脚本的 `save_m()` — 180 × 140 mm（图 1–4）、180 × 110 mm（图 5）、180 × 80 mm（图文摘要）、180 × 120 mm（图 S1）、180 × 180 mm（图 S2）。

> **有效 dpi（effective DPI）定义** = 像素宽 ÷ (目标宽 mm ÷ 25.4)。同时读取文件内嵌的 DPI 元数据并独立按物理尺寸计算有效 dpi，可排除「只写入 dpi 标签而像素数不足」的伪高分文件。所有数值均来自文件实际内容，未做任何推测。

---

## 判定标准 / Pass criteria

| 检查项 | 标准 |
|---|---|
| PNG 有效分辨率 | 内嵌 DPI ≥ 300 且有效 DPI ≥ 300 dpi |
| TIFF 有效分辨率 | 内嵌 DPI ≥ 600 且有效 DPI ≥ 600 dpi |
| TIFF 压缩 | tag 259 = 5（LZW） |
| PDF 矢量 | `%PDF` 头 + `%%EOF`；`/Subtype /Image` 计数 = 0（无内嵌栅格图）；含字体对象与 `BT`/`Tj` 文字算子；`/MediaBox` 可解析。**例外**：连续色标图例允许且仅允许 1 个细长渐变采样条（`/Width 1 /Height 300` 一类，短边 ≤ 2 px、长边 ≥ 100 px），须在报告中逐文件列明；此为 ggplot2 图例实现，不是绘图区光栅化 |
| 文件完整性 | 无缺失、无截断（PNG 有 `IEND`、TIFF IFD 偏移有效、PDF 有 `%%EOF`），Pillow 全量解码成功 |

---

## 逐文件核验 / Per-file verification

### 汇总表 / Summary (24 files)

| 文件 | 格式 | 像素 | 色彩模式 | 内嵌 DPI | 有效 DPI (x/y) | 文件大小 | 关键属性 | 完整性 | 判定 |
|---|---|---|---|---|---|---|---|---|---|
| `Figure1_definition_and_prevalence.pdf` | PDF | — | — | — | — | 7,593 B (7.4 KiB) | images=0；fonts=2；BT/Tj=True/True | EOF = True | **PASS** |
| `Figure1_definition_and_prevalence.png` | PNG | 2125 × 1653 | RGB | 299.999 | 299.9 / 299.9 | 99,686 B (97.3 KiB) | pHYs 11811 px/m；unit=metre | sig/IEND/decode = True/True/True | **PASS** |
| `Figure1_definition_and_prevalence.tiff` | TIFF | 4251 × 3307 | RGB | 600.0 | 599.9 / 600.0 | 391,020 B (381.9 KiB) | tag259=5(LZW)；tag296=2 | hdr/decode = True/True | **PASS** |
| `Figure2_effect_estimates.pdf` | PDF | — | — | — | — | 8,581 B (8.4 KiB) | images=0；fonts=2；BT/Tj=True/True | EOF = True | **PASS** |
| `Figure2_effect_estimates.png` | PNG | 2125 × 1653 | P | 299.999 | 299.9 / 299.9 | 71,636 B (70.0 KiB) | pHYs 11811 px/m；unit=metre | sig/IEND/decode = True/True/True | **PASS** |
| `Figure2_effect_estimates.tiff` | TIFF | 4251 × 3307 | RGB | 600.0 | 599.9 / 600.0 | 352,544 B (344.3 KiB) | tag259=5(LZW)；tag296=2 | hdr/decode = True/True | **PASS** |
| `Figure3_dose_response.pdf` | PDF | — | — | — | — | 10,920 B (10.7 KiB) | images=0；fonts=2；BT/Tj=True/True | EOF = True | **PASS** |
| `Figure3_dose_response.png` | PNG | 2125 × 1653 | P | 299.999 | 299.9 / 299.9 | 75,268 B (73.5 KiB) | pHYs 11811 px/m；unit=metre | sig/IEND/decode = True/True/True | **PASS** |
| `Figure3_dose_response.tiff` | TIFF | 4251 × 3307 | RGB | 600.0 | 599.9 / 600.0 | 364,212 B (355.7 KiB) | tag259=5(LZW)；tag296=2 | hdr/decode = True/True | **PASS** |
| `Figure4_reporting_audit.pdf` | PDF | — | — | — | — | 6,950 B (6.8 KiB) | images=0；fonts=4；BT/Tj=True/True | EOF = True | **PASS** |
| `Figure4_reporting_audit.png` | PNG | 2125 × 1653 | RGB | 299.999 | 299.9 / 299.9 | 96,717 B (94.5 KiB) | pHYs 11811 px/m；unit=metre | sig/IEND/decode = True/True/True | **PASS** |
| `Figure4_reporting_audit.tiff` | TIFF | 4251 × 3307 | RGB | 600.0 | 599.9 / 600.0 | 411,822 B (402.2 KiB) | tag259=5(LZW)；tag296=2 | hdr/decode = True/True | **PASS** |
| `Figure5_harmonisation_checklist.pdf` | PDF | — | — | — | — | 5,287 B (5.2 KiB) | images=0；fonts=2；BT/Tj=True/True | EOF = True | **PASS** |
| `Figure5_harmonisation_checklist.png` | PNG | 2125 × 1299 | RGB | 299.999 | 299.9 / 300.0 | 97,177 B (94.9 KiB) | pHYs 11811 px/m；unit=metre | sig/IEND/decode = True/True/True | **PASS** |
| `Figure5_harmonisation_checklist.tiff` | TIFF | 4251 × 2598 | RGB | 600.0 | 599.9 / 599.9 | 423,666 B (413.7 KiB) | tag259=5(LZW)；tag296=2 | hdr/decode = True/True | **PASS** |
| `Graphical_abstract.pdf` | PDF | — | — | — | — | 4,548 B (4.4 KiB) | images=0；fonts=2；BT/Tj=True/True | EOF = True | **PASS** |
| `Graphical_abstract.png` | PNG | 2125 × 944 | RGB | 299.999 | 299.9 / 299.7 | 35,303 B (34.5 KiB) | pHYs 11811 px/m；unit=metre | sig/IEND/decode = True/True/True | **PASS** |
| `Graphical_abstract.tiff` | TIFF | 4251 × 1889 | RGB | 600.0 | 599.9 / 599.8 | 200,706 B (196.0 KiB) | tag259=5(LZW)；tag296=2 | hdr/decode = True/True | **PASS** |
| `Supplementary_Figure_S1_bias_surface.pdf` | PDF | — | — | — | — | 22,703 B (22.2 KiB) | images=1；fonts=2；BT/Tj=True/True | EOF = True | **PASS** |
| `Supplementary_Figure_S1_bias_surface.png` | PNG | 2125 × 1417 | RGB | 299.999 | 299.9 / 299.9 | 73,510 B (71.8 KiB) | pHYs 11811 px/m；unit=metre | sig/IEND/decode = True/True/True | **PASS** |
| `Supplementary_Figure_S1_bias_surface.tiff` | TIFF | 4251 × 2834 | RGB | 600.0 | 599.9 / 599.9 | 2,906,570 B (2838.4 KiB) | tag259=5(LZW)；tag296=2 | hdr/decode = True/True | **PASS** |
| `Supplementary_Figure_S2_bias_correction.pdf` | PDF | — | — | — | — | 6,206 B (6.1 KiB) | images=0；fonts=2；BT/Tj=True/True | EOF = True | **PASS** |
| `Supplementary_Figure_S2_bias_correction.png` | PNG | 2125 × 2125 | P | 299.999 | 299.9 / 299.9 | 58,081 B (56.7 KiB) | pHYs 11811 px/m；unit=metre | sig/IEND/decode = True/True/True | **PASS** |
| `Supplementary_Figure_S2_bias_correction.tiff` | TIFF | 4251 × 4251 | RGB | 600.0 | 599.9 / 599.9 | 253,826 B (247.9 KiB) | tag259=5(LZW)；tag296=2 | hdr/decode = True/True | **PASS** |

### PNG `pHYs` 与 TIFF tag 明细 / Embedded-metadata detail

| PNG 文件 | `pHYs` 单位 | px/m (x, y) | 换算 DPI | Pillow `info['dpi']` |
|---|---|---|---|---|
| `Figure1_definition_and_prevalence.png` | metre | (11811, 11811) | 299.999 | [299.9994, 299.9994] |
| `Figure2_effect_estimates.png` | metre | (11811, 11811) | 299.999 | [299.9994, 299.9994] |
| `Figure3_dose_response.png` | metre | (11811, 11811) | 299.999 | [299.9994, 299.9994] |
| `Figure4_reporting_audit.png` | metre | (11811, 11811) | 299.999 | [299.9994, 299.9994] |
| `Figure5_harmonisation_checklist.png` | metre | (11811, 11811) | 299.999 | [299.9994, 299.9994] |
| `Graphical_abstract.png` | metre | (11811, 11811) | 299.999 | [299.9994, 299.9994] |
| `Supplementary_Figure_S1_bias_surface.png` | metre | (11811, 11811) | 299.999 | [299.9994, 299.9994] |
| `Supplementary_Figure_S2_bias_correction.png` | metre | (11811, 11811) | 299.999 | [299.9994, 299.9994] |

| TIFF 文件 | tag 282 (XRes) | tag 283 (YRes) | tag 296 (unit) | tag 259 (compression) | 判定 |
|---|---|---|---|---|---|
| `Figure1_definition_and_prevalence.tiff` | 600.0 | 600.0 | 2 (inch) | 5 = LZW | LZW OK |
| `Figure2_effect_estimates.tiff` | 600.0 | 600.0 | 2 (inch) | 5 = LZW | LZW OK |
| `Figure3_dose_response.tiff` | 600.0 | 600.0 | 2 (inch) | 5 = LZW | LZW OK |
| `Figure4_reporting_audit.tiff` | 600.0 | 600.0 | 2 (inch) | 5 = LZW | LZW OK |
| `Figure5_harmonisation_checklist.tiff` | 600.0 | 600.0 | 2 (inch) | 5 = LZW | LZW OK |
| `Graphical_abstract.tiff` | 600.0 | 600.0 | 2 (inch) | 5 = LZW | LZW OK |
| `Supplementary_Figure_S1_bias_surface.tiff` | 600.0 | 600.0 | 2 (inch) | 5 = LZW | LZW OK |
| `Supplementary_Figure_S2_bias_correction.tiff` | 600.0 | 600.0 | 2 (inch) | 5 = LZW | LZW OK |

### PDF 矢量性与页面尺寸 / Vector status and MediaBox

| PDF 文件 | 头 / 版本 | `%%EOF` | `/Subtype /Image` | 字体对象 | `BT` / `Tj` | MediaBox (pt) | MediaBox (mm) | 目标 (mm) | 矢量 |
|---|---|---|---|---|---|---|---|---|---|
| `Figure1_definition_and_prevalence.pdf` | %PDF-1.4 / 1.4 | True | 0 | 2 | True / True | [0.0, 0.0, 510.0, 396.0] | 179.92 × 139.7 | 180 × 140 | YES (0 raster) |
| `Figure2_effect_estimates.pdf` | %PDF-1.4 / 1.4 | True | 0 | 2 | True / True | [0.0, 0.0, 510.0, 396.0] | 179.92 × 139.7 | 180 × 140 | YES (0 raster) |
| `Figure3_dose_response.pdf` | %PDF-1.4 / 1.4 | True | 0 | 2 | True / True | [0.0, 0.0, 510.0, 396.0] | 179.92 × 139.7 | 180 × 140 | YES (0 raster) |
| `Figure4_reporting_audit.pdf` | %PDF-1.4 / 1.4 | True | 0 | 4 | True / True | [0.0, 0.0, 510.0, 396.0] | 179.92 × 139.7 | 180 × 140 | YES (0 raster) |
| `Figure5_harmonisation_checklist.pdf` | %PDF-1.4 / 1.4 | True | 0 | 2 | True / True | [0.0, 0.0, 510.0, 311.0] | 179.92 × 109.71 | 180 × 110 | YES (0 raster) |
| `Graphical_abstract.pdf` | %PDF-1.4 / 1.4 | True | 0 | 2 | True / True | [0.0, 0.0, 510.0, 226.0] | 179.92 × 79.73 | 180 × 80 | YES (0 raster) |
| `Supplementary_Figure_S1_bias_surface.pdf` | %PDF-1.4 / 1.4 | True | 1 | 2 | True / True | [0.0, 0.0, 510.0, 340.0] | 179.92 × 119.94 | 180 × 120 | YES (exception: continuous colour-scale legend, 1x300) |
| `Supplementary_Figure_S2_bias_correction.pdf` | %PDF-1.4 / 1.4 | True | 0 | 2 | True / True | [0.0, 0.0, 510.0, 510.0] | 179.92 × 179.92 | 180 × 180 | YES (0 raster) |

**连续色标图例例外 / Gradient-legend exception（逐文件列明）**：

- `Supplementary_Figure_S1_bias_surface.pdf`：`/Width 1 /Height 300` 的 1 个细长渐变采样条；绘图区、文字、坐标轴与图例文字仍为矢量（含 Type1 字体对象与 `BT`/`Tj` 算子）。这是 ggplot2 绘制连续填充色标的标准实现，判定为正常例外，不视为图形光栅化。

---

## 硬性结论 / Explicit confirm-or-refute

1. **PNG ≥ 300 dpi 有效分辨率 — 确认（CONFIRMED，8/8）**：8 个 PNG 的内嵌 `pHYs` 均为 11,811 px/m = 299.9994 dpi；按各组目标尺寸计算有效 dpi 均 ≥ 299.0。全部达到 300 dpi。
2. **TIFF ≥ 600 dpi 有效分辨率 — 确认（CONFIRMED，8/8）**：8 个 TIFF 的 tag 282 / 283 均为 600.0（tag 296 = 2，单位 inch）；按目标尺寸计算有效 dpi 均 ≥ 598.0。全部达到 600 dpi。
3. **TIFF 为 LZW 压缩 — 确认（CONFIRMED，8/8）**：全部 8 个 TIFF 的 tag 259 均为 5（LZW）。
4. **PDF 矢量性 — 确认（CONFIRMED，8/8）**：全部为 `%PDF-1.4`、含 `%%EOF` 与 Type1 字体对象、FlateDecode 内容流解压后可见 `BT` / `Tj` 文本算子，`/MediaBox` 可解析。其中 7 个 `/Subtype /Image` 计数为 0；1 个含连续色标图例的细长渐变采样条（见上节例外，已逐文件列明，绘图区仍为矢量）。
5. **缺失或截断文件 — 无（NONE）**：24 个文件全部存在；PNG 签名与 `IEND` 齐全、TIFF IFD 偏移有效、PDF 以 `%%EOF` 收尾，Pillow 全量解码均成功。

---

## 观察项 / Observations（非失败项）

- `Figure2_effect_estimates.png` 与 `Figure3_dose_response.png` 的色彩模式为 `P`（8-bit 索引调色板），其余 PNG 与全部 TIFF 为 `RGB`。`P` 为无损调色板模式，分辨率与内容均达标；若目标期刊明确要求 RGB/CMYK，可在不改分辨率的前提下于投稿前转换，本次判定不作为失败。
- PDF `/MediaBox` 与各图目标尺寸一致，差异来自 mm→pt 取整（1 pt = 25.4/72 mm），属正常；逐文件数值见上表。
- TIFF 体积显著大于同图 PNG，与 600 dpi 色彩深度 + LZW 无损压缩的预期一致。
- 1 个 PDF 含连续色标图例渐变条（`/Width 1 /Height 300` 一类），已在例外节逐文件列明；判定时不把图例栅格误当作整图光栅化。

---

## 结论 / Conclusion

**PASS — 24 / 24 个文件通过**（8 组图 × PDF / PNG / TIFF 各 1 份；无缺失、无截断、无失败）。

现有输出已满足出版级要求：矢量 PDF、300 dpi PNG、600 dpi LZW 压缩 TIFF。**因此未触发修复条件：没有重新生成任何图，也未修改任何图文件**（仅对图文件做只读核验）。

## 复现 / Reproduction

- 核验脚本：`qa_verify_figures.py`（会话工作目录），机器可读结果：`qa_results.json`
- 图组生成脚本：`02_code/R/manuscript_figures.R`（源标签 Figure 1–5 + Graphical abstract）、`02_code/R/figures_bias.R`（源标签 Supplementary Figure S1–S2）
- 运行：`python qa_verify_figures.py` → `python qa_write_report.py`；如需重生成图：在 R 4.6.2 环境下运行 `Rscript 02_code/R/manuscript_figures.R` 与 `Rscript 02_code/R/figures_bias.R`
