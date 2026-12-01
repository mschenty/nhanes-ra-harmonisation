# Reproducibility bundle — NHANES self-reported RA definition harmonisation

Archive accompanying the manuscript *Cycle-specific harmonisation of self-reported rheumatoid arthritis in NHANES: the 2011 response-category change, its misclassification burden, and consequences for effect estimates*.

> **Archive:** Deposited at Zenodo, DOI [10.5281/zenodo.24693827](https://doi.org/10.5281/zenodo.24693827) (v1.2.0). Source code repository: https://github.com/mschenty/nhanes-ra-harmonisation. Authors: Tianyi Chen (ORCID 0009-0003-6565-8938), Yiran Ma (ORCID 0009-0006-6024-8843), Ruixiao Song (ORCID 0009-0006-7828-0243), and Xiaolong Yu (ORCID 0009-0005-6001-6738).

## Contents

| Directory | What it holds |
|---|---|
| `01_data/` | Harmonised individual-level dataset (76,848 × 40) and summaries |
| `02_code/python/`, `02_code/R/` | All data-building, verification, analysis and figure scripts |
| `03_results/tables/` | All result tables underlying the manuscript numbers, including MEC-weight primary and interview-weight sensitivity estimates |
| `04_figures/` | Five main figures, two supplementary figures (S1-S2) plus graphical abstract (8 sets), each as vector PDF, 300 dpi PNG and 600 dpi LZW TIFF, plus QA report |
| `05_verification/` | Five-layer verification of the 2011 codebook change (official HTML/PDF copies, MD5, frequencies) |
| `06_audit/` | Paper-level reporting-audit matrices (both extraction passes) |
| `07_supplement/` | References, search queries, ready-to-paste methods paragraphs, legends |
| `MANIFEST.tsv`, `SHA256SUMS` | File inventory with checksums |

Verify a download with `sha256sum -c SHA256SUMS`.

## Pre-upload check

1. Replace `[AUTHOR_NAME]` / `[ORCID]` in `LICENSE` and `CITATION.cff`.
2. Scan text files only for sensitive strings, e.g. `grep -rniE --include="*.py" --include="*.R" --include="*.md" --include="*.tsv" --include="*.json" --include="*.cff" --exclude="README.md" --exclude="EXCLUSIONS.md" --exclude="数据可用性与代码可用性材料包.md" "access[_ -]?token|secret[_ -]?key|passwd|bearer " .` and review `MANIFEST.tsv`. The exclude list avoids the command quoting itself. Do not grep the binary figure files: compressed bytes can contain arbitrary short ASCII strings.
3. After the Zenodo deposit exists, fill `doi` / `url` in `CITATION.cff` and the data-availability statements in the manuscript.

## Environment

- Python 3.13: pandas, pypdf, requests
- R 4.6.2: survey, splines, data.table, ggplot2, cowplot
- OS used for the published numbers: Windows (paths in scripts are project-relative where possible)

## Execution order

1. `02_code/python/download_nhanes.py` — fetch the eight `MCQ_*.XPT` and other components from CDC. Note the CBC file name change: 2003-2004 is `L25_C.XPT`, while 2005-2018 uses `CBC_D.XPT` through `CBC_J.XPT`; `build_paper_dataset.py` encodes this mapping explicitly and fails loudly on any missing file or column. All eight cycles contribute CBC data (v1 erroneously began at 2005-2006).
2. `02_code/python/build_paper_dataset.py` — rebuild `01_data/paper_dataset.tsv`.
3. `02_code/python/verify_nhanes_codebook.py`, `verify_nhanes_recompute.py`, `verify_questionnaire_pdf.py`, `verify_external_sources.py` — reproduce the verification layer.
4. `02_code/R/paper_analysis.R` — reproduce all tables in `03_results/tables/`.
5. `02_code/R/manuscript_figures.R` — reproduce `04_figures/`.
6. `02_code/python/audit_ra_definition_reporting.py` and `audit_recheck.py` — reproduce `06_audit/`.

## Funding

This work was supported by the Changzhou High-Level Medical Talents Training Project (2022CZBJ109), the Open Project of the Jiangsu Key Laboratory of Laboratory Medicine (JSKLM-Y-2026-02), the Science and Technology Project of Changzhou Health Commission (QN202547), and the Health Science and Technology Development Project of the Three-Year Special Action for Strengthening Medical Services (2025–2027) in Public Medical Institutions of Wujin District (WJZD202502).

## Licence

- Code: MIT (`LICENSE`).
- Data, result tables, verification materials and documentation: CC BY 4.0.
- Source data are public-use, de-identified files from CDC/NCHS NHANES 2003–2018. The authors are not affiliated with NCHS; NCHS does not endorse this analysis. Full texts of cited open-access articles are NOT redistributed (see `EXCLUSIONS.md`).

## Reporting-audit caveat

The two extraction passes use different rule sets written and run by one author; there was no second reviewer and no blinding. The paper-level matrices are published so that readers can recompute every judgement, not as a substitute for dual review.
