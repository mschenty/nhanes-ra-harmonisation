# Reproducibility bundle — NHANES self-reported RA definition harmonisation

Archive accompanying the manuscript *Beyond valid codes: a source-verified workflow for cross-cycle harmonisation of self-reported outcomes in public-use surveys* (worked example: self-reported rheumatoid arthritis in the National Health and Nutrition Examination Survey).

> **Archive:** Zenodo **concept DOI** [10.5281/zenodo.24274662](https://doi.org/10.5281/zenodo.24274662) represents all versions; the prior **v1.2.0 version DOI** is [10.5281/zenodo.24717029](https://doi.org/10.5281/zenodo.24717029). A Zenodo API check on 2026-12-24 showed the v1.2.0 record as **restricted**; it must be made public before journal data-availability review. This local folder is **v1.4.0**, a figure-mapping and documentation update aligned to the 2026-12-26 MRM submission copy. Data, analysis code, result tables, figure binaries and reference content are unchanged. The published v1.3.0 version DOI is [10.5281/zenodo.25652743](https://doi.org/10.5281/zenodo.25652743). After v1.4.0 is uploaded as a new Zenodo version, Zenodo will assign another version DOI. Source code repository: https://github.com/mschenty/nhanes-ra-harmonisation. Authors: Tianyi Chen (ORCID 0009-0003-6565-8938), Yiran Ma (ORCID 0009-0006-6024-8843), Ruixiao Song (ORCID 0009-0006-7828-0243), and Xiaolong Yu (ORCID 0009-0005-6001-6738). A local reference-consistency rebuild was completed on 2026-12-25; it rebuilt local manifests/checksums/zip only and did not perform a Zenodo or GitHub upload.
>
> **v1.3.0 reference sync (initial 2026-12-24; local rebuild 2026-12-25):** Reference lists and supplement cross-references were re-aligned to the current MRM manuscript's strict first-citation Vancouver order (1–45). The 2026-12-25 check corrected author/group-author details, the Lumley 2010 publication place, stale citation-group and Word-layout notes, then regenerated `MANIFEST.tsv`, `SHA256SUMS` and the zip. Data values, analysis code, result tables and figures are unchanged. The archive Markdown retains its original full page-range/PMID style and the previously requested compact combined 23/24 block; in the current Word manuscript, references 23 and 24 are separate automatically numbered paragraphs.

> **v1.4.0 figure sync (2026-12-26):** The final MRM submission uses three main figures and four supplementary figures. Archived source filenames remain unchanged: `Figure5_harmonisation_checklist` → Figure 1; `Figure1_definition_and_prevalence` → Figure 2; `Figure2_effect_estimates` → Figure 3; `Figure3_dose_response` → Supplementary Figure S1; `Supplementary_Figure_S1_bias_surface` → S2; `Supplementary_Figure_S2_bias_correction` → S3; and `Figure4_reporting_audit` → S4. `Graphical_abstract` is optional and unnumbered. Exact manuscript captions and upload mapping are in `07_supplement/FIGURE_LEGENDS.md`. This local v1.4.0 rebuild does not publish to Zenodo or GitHub and does not overwrite the released v1.3.0 assets.

## Contents

| Directory | What it holds |
|---|---|
| `01_data/` | Harmonised individual-level dataset (76,848 × 40) and summaries |
| `02_code/python/`, `02_code/R/` | All data-building, verification, analysis and figure scripts |
| `03_results/tables/` | All result tables underlying the manuscript numbers, including MEC-weight primary and interview-weight sensitivity estimates |
| `04_figures/` | Eight unchanged source-output sets (generator labels Figure 1–5, Supplementary Figure S1–S2 and Graphical abstract), each as vector PDF, 300 dpi PNG and 600 dpi LZW TIFF, plus QA report. For the 2026-12-26 MRM submission, the final display mapping is Figure 1=`Figure5_harmonisation_checklist`, Figure 2=`Figure1_definition_and_prevalence`, Figure 3=`Figure2_effect_estimates`, Supplementary S1=`Figure3_dose_response`, S2=`Supplementary_Figure_S1_bias_surface`, S3=`Supplementary_Figure_S2_bias_correction`, S4=`Figure4_reporting_audit`; Graphical abstract is optional and unnumbered. See `07_supplement/FIGURE_LEGENDS.md`. |
| `05_verification/` | Five-layer verification of the 2011 codebook change (official HTML/PDF copies, MD5, frequencies) |
| `06_audit/` | Paper-level reporting-audit matrices (both extraction passes) |
| `07_supplement/` | References, search queries, ready-to-paste methods paragraphs, legends |
| `MANIFEST.tsv`, `SHA256SUMS` | Classified payload inventory and checksums; top-level metadata files follow the bundle's original convention and are not listed in these two checksum manifests |

Verify a download with `sha256sum -c SHA256SUMS`.

## Pre-upload check

1. Confirm author/copyright text in `LICENSE` and the author ORCIDs in `CITATION.cff`; `CITATION.cff` is prefilled for this project.
2. Scan text files only for sensitive strings, e.g. `grep -rniE --include="*.py" --include="*.R" --include="*.md" --include="*.tsv" --include="*.json" --include="*.cff" --exclude="README.md" --exclude="EXCLUSIONS.md" --exclude="数据可用性与代码可用性材料包.md" "access[_ -]?token|secret[_ -]?key|passwd|bearer " .` and review `MANIFEST.tsv`. The exclude list avoids the command quoting itself. Do not grep the binary figure files: compressed bytes can contain arbitrary short ASCII strings.
3. After the v1.4.0 Zenodo version is published and public, record its new version DOI in `CITATION.cff`/this README if version-specific citation is desired; the concept DOI `10.5281/zenodo.24274662` and GitHub URL can be used only after both are publicly accessible. Update the manuscript Data Availability statement to match the public Zenodo/GitHub state.

## Environment

- Python 3.13: pandas, pypdf, requests
- R 4.6.2: survey, splines, data.table, ggplot2, cowplot
- OS used for the published numbers: Windows (paths in scripts are project-relative where possible)

## Execution order

1. `02_code/python/download_nhanes.py` — fetch the eight `MCQ_*.XPT` and other components from CDC. Note the CBC file name change: 2003-2004 is `L25_C.XPT`, while 2005-2018 uses `CBC_D.XPT` through `CBC_J.XPT`; `build_paper_dataset.py` encodes this mapping explicitly and fails loudly on any missing file or column. All eight cycles contribute CBC data (v1 erroneously began at 2005-2006).
2. `02_code/python/build_paper_dataset.py` — rebuild `01_data/paper_dataset.tsv`.
3. `02_code/python/verify_nhanes_codebook.py`, `verify_nhanes_recompute.py`, `verify_questionnaire_pdf.py`, `verify_external_sources.py` — reproduce the verification layer.
4. `02_code/R/paper_analysis.R` — reproduce all tables in `03_results/tables/`.
5. `02_code/R/manuscript_figures.R` — reproduce the unchanged source filenames in `04_figures/`; the final manuscript display numbering is mapped in `07_supplement/FIGURE_LEGENDS.md`.
6. `02_code/python/audit_ra_definition_reporting.py` and `audit_recheck.py` — reproduce `06_audit/`.
7. `02_code/python/apply_references.py`, `renumber_vancouver.py` and `build_manuscript_html.py` are retained as provenance for the earlier Markdown citation/HTML workflow and are not part of the data-analysis reproduction chain. Their historical comments or hard-coded old-draft strings should not be read as current manuscript metadata. The authoritative current reference outputs are `07_supplement/references_vancouver.md`, `references_final.md`, `reference_numbering_map_v1.3.0.tsv` and `references.bib`.

## Funding

This work was supported by the Changzhou High-Level Medical Talents Training Project (2022CZBJ109), the Open Project of the Jiangsu Key Laboratory of Laboratory Medicine (JSKLM-Y-2026-02), the Science and Technology Project of Changzhou Health Commission (QN202547), and the Health Science and Technology Development Project of the Three-Year Special Action for Strengthening Medical Services (2025–2027) in Public Medical Institutions of Wujin District (WJZD202502).

## Licence

- Code: MIT (`LICENSE`).
- Data, result tables, verification materials and documentation: CC BY 4.0.
- Source data are public-use, de-identified files from CDC/NCHS NHANES 2003–2018. The authors are not affiliated with NCHS; NCHS does not endorse this analysis. Full texts of cited open-access articles are NOT redistributed (see `EXCLUSIONS.md`).

## Reporting-audit caveat

The two extraction passes use different rule sets written and run by one author; there was no second reviewer and no blinding. The paper-level matrices are published so that readers can recompute every judgement, not as a substitute for dual review.
