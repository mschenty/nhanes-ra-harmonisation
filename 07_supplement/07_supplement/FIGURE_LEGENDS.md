# Figure legends and source-file mapping

# 图注与源文件映射（NHANES 自报 RA 跨周期协调）

> **v1.4.0 更新日期：2026-12-26。** 本文件第一至第三节逐字同步最终投稿副本
> `MRM/Manuscript_BMC_MRM_submission_20261226.docx` 的 Figure legends 与
> Additional file descriptions。为保持分析代码输出文件名、图片二进制校验值和
> 历史复现链不变，`04_figures/` 中的源文件名不重命名；投稿系统上传时按下列映射
> 选择对应 PDF/PNG/TIFF 文件。

---

## 1. Final manuscript-to-archive mapping / 最终稿图号与包内源文件映射

| Final manuscript item | Archived source-file stem in `04_figures/` | Contents |
|---|---|---|
| Figure 1 | `Figure5_harmonisation_checklist` (.pdf/.png/.tiff) | Main text Figure 1; minimum harmonisation workflow and reporting set. |
| Figure 2 | `Figure1_definition_and_prevalence` (.pdf/.png/.tiff) | Main text Figure 2; verified code map, prevalence and agreement. |
| Figure 3 | `Figure2_effect_estimates` (.pdf/.png/.tiff) | Main text Figure 3; illustrative downstream effect estimates. |
| Supplementary Figure S1 | `Figure3_dose_response` (.pdf/.png/.tiff) | Dose-response, exposure distributions and sample flow. |
| Supplementary Figure S2 | `Supplementary_Figure_S1_bias_surface` (.pdf/.png/.tiff) | Schematic disease-substitution surface. |
| Supplementary Figure S3 | `Supplementary_Figure_S2_bias_correction` (.pdf/.png/.tiff) | Observed, decomposed and scenario estimates. |
| Supplementary Figure S4 | `Figure4_reporting_audit` (.pdf/.png/.tiff) | Bounded reporting audit and extraction agreement. |
| Not numbered | `Graphical_abstract` | Optional graphical/visual abstract or archive image; not a main-text or supplementary figure number. |

Each stem has `.pdf`, `.png` and `.tiff` versions in `04_figures/`. The source R scripts retain their original output basenames; labels such as `Figure3_*`, `Figure4_*`, `Supplementary_Figure_S1_*` and `Supplementary_Figure_S2_*` below are therefore generator filenames, not the final MRM manuscript numbers.

## 2. Exact final manuscript figure legends / 最终手稿图注

Figure 1. Minimum harmonisation procedure and reporting set. The figure presents the cycle-identification, codebook verification, cycle-specific mapping, outcome construction, survey-design specification and reporting steps, followed by the nine-item minimum reporting set. It is an operational summary of the proposed workflow.

Figure 2. Verified coding map and definition sensitivity in the NHANES-RA worked example. Panels show the official response-code map, survey-weighted prevalence under alternative definitions, era-specific prevalence and classification agreement. The uniform numeric rules are included as demonstration alternatives, not as assignments of error to published studies. Agreement statistics use the cycle-specific operational definition as reference, not clinical diagnosis.

Figure 3. Illustrative downstream estimates under alternative harmonisation choices. Panels show odds ratios for inflammatory indices, era-stratified estimates and sensitivity analyses. These results demonstrate definition sensitivity only; they do not support aetiological interpretation or a formal claim that two definitions yield statistically different effects.

Supplementary Figure S1. Dose–response, exposure distributions and sample flow. Panels A and B show natural-cubic-spline curves for SII and PIV, with odds ratios relative to the median exposure and 95% confidence intervals on a log2 scale. SII showed non-linearity under both definitions (P = 0.0006 and P = 0.0004), whereas PIV did not (P = 0.423 and P = 0.287). Panel C shows median, interquartile and 5th–95th percentile ranges for the four inflammatory indices among 40,600 participants with complete index data. Panel D shows the sample flow from 76,848 records to 44,688 adults with valid arthritis information, 40,600 with complete inflammatory indices and 36,662 with complete covariates and weights.

Supplementary Figure S2. Schematic disease-substitution surface. The surface illustrates a descriptive log-OR-scale combination of substituted-disease and target-disease estimates as a function of the substituted-disease effect and its share among captured cases. The marked point is illustrative and does not represent an observed pooled estimate. The surface is not fitted to survey data, performs no correction and does not imply that a pooled odds ratio is an algebraic weighted average of stratum-specific odds ratios.

Supplementary Figure S3. Observed, decomposed and scenario estimates. Panel A shows stratum-specific, era-specific and pooled odds ratios per doubling of log2(SII). Panel B compares the observed naive pooled estimate, an approximate case-share decomposition, the post-2011 harmonised reference estimate and probabilistic scenarios under assumed priors. The decomposition has no confidence interval, and the Monte Carlo interval is a simulation interval rather than a design-based confidence interval. The harmonised definition remains an operational self-report definition, not a clinical reference standard.

Supplementary Figure S4. Reporting completeness and extraction agreement. Panel A shows reporting completeness among 60 open-access papers under two separately implemented extraction rule sets. Panel B shows annual PubMed counts from a field-limited search. Panel C shows agreement between extraction passes for the type variable, numeric code, cycle-specific mapping and weight reporting. Panel D states the audit scope: it assesses whether definition details were written down, not whether unpublished code, self-reported RA validity or published results were correct. The audit was not a blinded dual review.

## 3. Additional file descriptions / 最终稿附加图片说明

Supplementary Figure S1. Dose–response curves, inflammatory-index distributions and sample flow.

Supplementary Figure S2. Schematic disease-substitution surface and descriptive scenario framework.

Supplementary Figure S3. Observed, decomposed and simulation-based scenario estimates.

Supplementary Figure S4. Bounded documentation audit of reporting completeness and extraction agreement.

Supplementary Tables S1 and S2 remain documented in `补充材料_S1_S2_与情景分析方法.md`; this v1.4.0 update changes figure mapping and documentation only, not table contents or numerical results.

## 4. Journal upload note / 投稿系统选图说明

- Main text uploads: use `Figure5_harmonisation_checklist.*` as Figure 1, `Figure1_definition_and_prevalence.*` as Figure 2, and `Figure2_effect_estimates.*` as Figure 3.
- Supplementary image uploads: use `Figure3_dose_response.*` as Supplementary Figure S1, `Supplementary_Figure_S1_bias_surface.*` as S2, `Supplementary_Figure_S2_bias_correction.*` as S3, and `Figure4_reporting_audit.*` as S4.
- `Graphical_abstract.*` is optional visual-abstract material and is not one of Figures 1–3 or Supplementary Figures S1–S4.
- The detailed panel-level text in Section 5 is retained as an archive/provenance description. If a journal submission field requires only the concise caption, use Section 2 rather than combining it with Section 5.

---

## 5. Archived panel-level descriptions by generated source filename / 按源文件名保留的面板级技术说明

> The text below preserves the v1.3.0 bilingual technical descriptions for reproducibility. Headings identify the unchanged generated filenames and add the final manuscript display number. They are not a second numbering scheme.


### Source output `Figure1_definition_and_prevalence` — final manuscript Figure 2 — 定义与患病率 / Definition and prevalence

**中文图注**：（A）CDC/NCHS 八个官方 codebook（2003–2018，周期后缀 C–J）的响应类别编码图。`MCQ190`（2003–2008，C–E）与 `MCQ191`（2009–2010，F）为 1 = RA、2 = OA；`MCQ195`（2011–2018，G–J）反转为 1 = OA、2 = RA；虚线标出 2011–2012 变更点，CDC 注记为「响应类别变更而题干未变」。（B）按四种定义的 survey 加权自报 RA / OA 患病率（点估计与 95% CI）：按周期 harmonised、统一「取值 = 2」、统一「取值 = 1」、harmonised OA；完成 MEC 检查的 44,688 名 20 岁及以上成人，权重 `WTMEC2YR/8`，设计基置信区间；目标总体为完成 MEC 检查的成人，故该患病率不应解读为一般成人总体患病率。（C）2003–2010 与 2011–2018 两期的加权 RA 患病率：仅 harmonised 定义跨期平稳。（D）两期的加权一致性统计量（敏感度、特异度、PPV、NPV、kappa）：2011 年前统一「取值 = 2」的规则敏感度为 0、PPV 为 0、kappa ≈ −0.06，即标签近乎完全对调。

**English legend**: (A) Response-code map from eight CDC/NCHS official codebooks (cycle suffixes C–J, 2003–2018). `MCQ190` (2003–2008, C–E) and `MCQ191` (2009–2010, F) use 1 = RA, 2 = OA; `MCQ195` (2011–2018, G–J) reverses this to 1 = OA, 2 = RA. The dashed line marks the 2011–2012 change, with the CDC note that response categories changed without changing the question. (B) Survey-weighted prevalence (%) with 95 % confidence intervals under four definitions: cycle-harmonised RA, a single pooled `code == 2` rule, a single pooled `code == 1` rule, and harmonised OA; 44,688 MEC-examined adults aged >=20 years, weight `WTMEC2YR/8`, design-based CI; the target population is MEC-examined adults, so these estimates should not be read as prevalence in the general adult population. (C) Weighted RA prevalence in 2003–2010 versus 2011–2018: only the harmonised definition is stable across the change. (D) Weighted agreement statistics (sensitivity, specificity, PPV, NPV, kappa) by era; before 2011 the pooled `code == 2` rule yields sensitivity 0, PPV 0 and kappa ≈ −0.06, a near-complete label swap.

### Source output `Figure2_effect_estimates` — final manuscript Figure 3 — 效应估计 / Effect estimates

**中文图注**：四面板森林图，比较三种 RA 定义下的暴露—结局关联。（A）四种炎症指数（SII、NLR、PLR、PIV）× 三种定义：每翻倍指数的 OR（95% CI）；n = 36,662，调整年龄、性别、种族、BMI、PIR 与周期。（B）SII 四分位对比（Q4 vs Q1）：harmonised Q4 OR = 1.184，统一「取值 = 2」Q4 OR = 0.983。（C）分期（domain analysis）的 SII 每翻倍 OR：2011 年前 harmonised 等价于「取值 = 1」，2011 年后等价于「取值 = 2」。（D）敏感性分析（非加权 logistic、访谈权重、追加白蛋白与肌酐、最小调整大样本、仅 RA vs OA）下 SII 每翻倍的 OR；H = harmonised，C2 = 统一「取值 = 2」。图示点估计向无效值移动，精度与显著性判定亦随之变化；本文不据此声称两定义的效应估计存在统计学差异。

**English legend**: Four-panel forest plots comparing exposure–outcome associations under three RA definitions. (A) Four inflammatory indices (SII, NLR, PLR, PIV) × three definitions: odds ratio per doubling of the index (95 % CI); n = 36,662, adjusted for age, sex, race, BMI, poverty-to-income ratio and cycle. (B) SII quartile contrast (Q4 vs Q1): harmonised Q4 OR = 1.184, pooled `code == 2` Q4 OR = 0.983. (C) Era-stratified (domain analysis) OR per doubling of SII: pre-2011 the harmonised definition equals `code == 1`, post-2011 it equals `code == 2`. (D) Sensitivity analyses (unweighted logistic, interview weight, additional albumin and creatinine, minimal adjustment with larger n, RA vs OA only) for OR per doubling of SII; H = harmonised, C2 = pooled `code == 2`. Point estimates move toward the null, with corresponding changes in precision and statistical significance; we do not claim that the effect estimates under the two definitions differ statistically.

### Source output `Figure3_dose_response` — final manuscript Supplementary Figure S1 — 剂量–反应 / Dose–response

**中文图注**：（A、B）SII 与 PIV 的限制性立方样条（RCS）剂量–反应曲线：相对中位值的 OR（95% CI），横轴为 log2 尺度，图注给出 harmonised 与统一「取值 = 2」两条曲线的非线性 Wald 检验 p 值。（C）四种炎症指数的暴露分布：中位数、四分位距与第 5–95 百分位范围（log10 纵轴）；n = 40,600（四个指数均完整）。（D）样本流程图：8 个周期全部记录 76,848 → 年龄 ≥ 20 且关节炎信息有效 44,688 → 炎症指数完整 40,600 → 协变量与权重完整 36,662；**八个周期均有 CBC 文件**（2003—2004 为 `L25_C.XPT`，2005—2018 为 `CBC_D.XPT` 至 `CBC_J.XPT`）。SII 在 harmonised 与统一「取值 = 2」两种定义下均检出偏离线性（df = 2 联合 Wald 检验 P = 0.0006 与 0.0004）；PIV 在两种定义下均未检出（P = 0.423 与 0.287）。

**English legend**: (A, B) Restricted cubic spline (RCS) dose–response curves for SII and PIV: odds ratio (95 % CI) versus the median, on a log2 exposure scale; captions report the Wald test p-values for non-linearity for the harmonised and pooled `code == 2` curves. (C) Exposure distributions of the four indices: median, interquartile range and 5th–95th percentile range on a log10 axis; n = 40,600 with all four indices complete. (D) Sample flow: 76,848 records from 8 cycles → 44,688 adults aged ≥ 20 with valid arthritis data → 40,600 with complete inflammatory indices → 36,662 with complete covariates and weights. **All eight cycles contribute CBC data** (2003-2004: `L25_C.XPT`; 2005-2018: `CBC_D.XPT` through `CBC_J.XPT`). SII departs from linearity under **both** definitions (df = 2 joint Wald test P = 0.0006 and 0.0004); PIV does not (P = 0.423 and 0.287).

### Source output `Figure4_reporting_audit` — final manuscript Supplementary Figure S4 — 报告审计 / Reporting audit

**中文图注**：（A）60 篇开放获取论文的 RA 定义报告完整度（%），由同一作者分别编写并独立运行的两套规则集（首次 / 第二次抽取；**非盲法双人评阅**）下六个条目：是否命名类型变量、是否写明数值编码、是否给出分周期映射、是否注明 2011 变更、权重（严格规则）、权重（宽松规则）。（B）2018–2026 年 NHANES-RA 论文逐年 PubMed 命中数，检索式为 `TITLE_ABS` 字段限定 + `SRC:MED`。（C）两轮抽取之间的一致性（%）：类型变量、数值编码、分周期映射、权重；权重条目因规则宽严而差异最大。（D）审计范围声明框：本审计衡量的是「RA 定义细节是否被写进论文」，而非「任何已发表分析是否正确」；不衡量未公开脚本中的编码、自报 RA 的效度或已发表结论的正确性；解读为报告实践中的可复现性缺口，并据此提出最低报告集。

**English legend**: (A) RA-definition reporting completeness (%) in 60 open-access papers under two rule sets written separately by the same author and run independently (first / second extraction; **not a blinded dual review**), across six items: naming the type variable, stating the numeric code, giving a cycle-specific mapping, noting the 2011 change, weight (strict rule), weight (broad rule). (B) PubMed hits per year (2018–2026) for NHANES-RA publications, from a `TITLE_ABS` field-limited search restricted to `SRC:MED`. (C) Agreement between the two extraction passes (%) for type variable, numeric code, cycle-specific mapping and weight; the weight item differs most because of rule strictness. (D) Scope statement: the audit measures whether RA-definition details are written down, not whether any published analysis is correct; it does not assess coding in unpublished scripts, the validity of self-reported RA, or the correctness of published results. It is interpreted as a reproducibility gap in reporting practice, motivating a minimum reporting set.

### Source output `Figure5_harmonisation_checklist` — final manuscript Figure 1 — 协调清单 / Harmonisation checklist

**中文图注**：（A）最低协调流程（六步竖向流程图）：① 确定周期；② 读取该周期 codebook；③ 按周期映射 RA / OA 编码；④ 将 `MCQ160A` 关节炎总问题与类型变量组合；⑤ 合并周期并将 `WTMEC2YR` 除以周期数（保留 `SDMVPSU` / `SDMVSTRA` 用于方差估计）；⑥ 在 Methods 中报告映射表。（B）最低报告集（九项）：合并周期、关节炎总问题变量、各周期类型变量、各周期 RA 数值编码、银屑病 / 其他类别、缺失 / 拒答 / 不知道、权重变量与除数、 strata 与 PSU、关于 2011 变更的声明；适合写成 Methods 中的一段话。

**English legend**: (A) Minimum harmonisation procedure, a six-step vertical flowchart: (1) identify the cycle; (2) read that cycle's codebook; (3) map RA / OA codes for this cycle; (4) combine the `MCQ160A` arthritis gate with the type variable; (5) pool cycles and divide `WTMEC2YR` by the number of cycles (retaining `SDMVPSU` / `SDMVSTRA` for variance estimation); (6) report the mapping table in Methods. (B) Minimum reporting set (nine items): cycles combined, arthritis gate variable, type variable per cycle, numeric RA code per cycle, psoriatic / other categories, missing / refused / don't know, weight variable and divisor, strata and PSU, and a statement about the 2011 change — suitable for a single-paragraph Methods statement.

### Source output `Graphical_abstract` — optional graphical abstract, not assigned a manuscript figure number

**中文图注**：左右两栏对照 2011 年前后的编码翻转：2011 年前（`MCQ190` / `MCQ191`，C–F 周期，2003–2010）为 1 = RA、2 = OA；2011 年起（`MCQ195`，G–J 周期，2011–2018）为 1 = OA、2 = RA；主题句「同一问题，不同响应编码」。底部给出单一规则合并的后果：1,922 名 OA 被误判为 RA、1,171 名 RA 被漏掉，SII 每翻倍的 OR 由 1.100（95% CI 1.015—1.192，P = 0.022）移向 1.035（0.969—1.106，P = 0.308）。

**English legend**: Two-panel contrast of the code reversal before and after 2011. Before 2011 (`MCQ190` / `MCQ191`, cycles C–F, 2003–2010): 1 = RA, 2 = OA. From 2011 (`MCQ195`, cycles G–J, 2011–2018): 1 = OA, 2 = RA. Headline: "Same question, different response codes". Bottom line gives the consequence of pooling under a single rule: 1,922 OA participants labelled as RA and 1,171 RA cases missed, with the OR per doubling of SII moving from 1.100 (95 % CI 1.015-1.192, P = 0.022) to 1.035 (0.969-1.106, P = 0.308).

*缩写 / Abbreviations*: RA, rheumatoid arthritis / 类风湿关节炎；OA, osteoarthritis / 骨关节炎；NHANES, National Health and Nutrition Examination Survey；SII, systemic immune-inflammation index；NLR, neutrophil-to-lymphocyte ratio；PLR, platelet-to-lymphocyte ratio；PIV, pan-immune-inflammation value；OR, odds ratio；CI, confidence interval；PPV / NPV, positive / negative predictive value；RCS, restricted cubic spline；CBC, complete blood count；PSU, primary sampling unit；PIR, poverty-to-income ratio。

**文件清单（24 个文件 / Inventory, 24 files）**：`Figure1_definition_and_prevalence.pdf`、`Figure1_definition_and_prevalence.png`、`Figure1_definition_and_prevalence.tiff`；`Figure2_effect_estimates.pdf`、`Figure2_effect_estimates.png`、`Figure2_effect_estimates.tiff`；`Figure3_dose_response.pdf`、`Figure3_dose_response.png`、`Figure3_dose_response.tiff`；`Figure4_reporting_audit.pdf`、`Figure4_reporting_audit.png`、`Figure4_reporting_audit.tiff`；`Figure5_harmonisation_checklist.pdf`、`Figure5_harmonisation_checklist.png`、`Figure5_harmonisation_checklist.tiff`；`Graphical_abstract.pdf`、`Graphical_abstract.png`、`Graphical_abstract.tiff`；`Supplementary_Figure_S1_bias_surface.pdf/.png/.tiff`、`Supplementary_Figure_S2_bias_correction.pdf/.png/.tiff`（均位于 `04_figures/`；每组提供矢量 PDF、300 dpi PNG、600 dpi LZW TIFF 三种格式）。源文件 `Supplementary_Figure_S1_bias_surface.pdf` 的 PDF 含 1 个 `/Width 1 /Height 300` 连续色标渐变采样条，属 ggplot2 图例实现的正常例外，已在 `figure_qa_report.md` 逐文件列明。

**局限说明 / Limitation**：本组图仅用于支撑 NHANES 自报 RA 定义协调（harmonisation）方法学论文，说明跨 2011 年响应类别变更的编码映射规则、错分对效应量的影响与最低报告规范；**不得解读为「任何已发表研究采用了错误的 RA 定义」，也不得用作指称某篇已发表论文结论有误的证据**。源文件 `Figure4_reporting_audit`（最终 Supplementary Figure S4）的报告审计只评估 RA 定义细节是否被写明，不评估任何已发表分析的正确性；harmonisation 仅解决编码一致性，不解决自报 RA 相对临床诊断的表型效度。文献中常引用的「约 85% 一致」是自报**关节炎整体**与临床参照之间的约数，主要来自 BRFSS 验证研究，引证来源不一，既非 NHANES 导出量，也非自报 RA 的敏感度或特异度；自报 RA 的阳性预测值随人群与参照标准差异很大。

**复现脚本 / Reproduction script**：`02_code/R/manuscript_figures.R`（生成源标签 Figure 1–5 + 图文摘要）与 `02_code/R/figures_bias.R`（生成源标签 Supplementary Figure S1–S2），共生成 24 个文件；数据源为 `03_results/tables/*.tsv`、`03_results/tables/10_bias_B2_*.tsv` 与 `01_data/paper_index_distributions.tsv`；R 4.6.2，依赖 ggplot2、cowplot、data.table、scales、splines 与 `02_code/R/theme_pub.R`。

### Source output `Supplementary_Figure_S1_bias_surface` — final manuscript Supplementary Figure S2 — 替代疾病混合示意曲面 / Schematic disease-substitution surface（v2, 2026-11-09 修订）

**中文图注**：**示意性**曲面。颜色编码在 log-OR 尺度上按捕获病例份额加权的合并估计 `log(OR_obs) = w·log(OR_S) + (1 − w)·log(OR_D)`，随替代疾病效应 `OR_S`（横轴）与被捕获病例中替代疾病（OA）病例所占份额 `w`（纵轴）变化，目标水平固定为 1.100（合并 harmonised 估计）。虚线为零界边界 `OR_obs = 1`。黑点仅为一组示意参数（illustrative configuration，`OR_S = 1.022`、加权 `w = 0.681`），**不代表实际观测到的 pooled OR 构型**。曲面固定的目标水平 1.100 与 §3.7 探索性分解所用的 2011 年后分层估计 OR_D = 1.072 不是同一个量；图中按病例份额加权的描述性近似 1.037 与黑点位置也并非同一计算。曲面是人为定义的示意函数，不拟合实际 pooled logistic 回归，不承担校正作用。该图仅用于说明合并估计的方向可能随替代疾病效应及其份额而改变：**合并 logistic 回归的 OR 不是分层 OR 的代数加权平均**（OR 非可折叠性，且受共同对照组构成、权重与协变量调整影响）；本图不用于任何校正计算，也不构成恒等式。

**English legend**: **Schematic** surface. Colour encodes a pooled estimate weighted on the log-OR scale, `log(OR_obs) = w·log(OR_S) + (1 - w)·log(OR_D)`, as a function of the substituted-disease effect `OR_S` (x-axis) and the share `w` of substituted-disease (OA) cases among captured cases (y-axis), at a fixed target level of 1.100 (the pooled harmonised estimate). The dashed line is the null boundary `OR_obs = 1`. The black point is an **illustrative configuration only** (`OR_S = 1.022`, weighted `w = 0.681`) and does not represent an observed pooled-OR configuration. The fixed target level of 1.100 is not the same quantity as the post-2011 stratum estimate OR_D = 1.072 used in the exploratory decomposition in §3.7, and the descriptive case-share-weighted approximation of 1.037 is a different calculation from the marked point. The surface is an artificially defined schematic function, is not fitted to an actual pooled logistic regression and carries no correction function. The figure illustrates only how the direction of a pooled estimate might change with the substituted-disease effect and its share. **A pooled odds ratio is not an algebraic weighted average of stratum odds ratios** (non-collapsibility; the pooled estimate also depends on the composition of the common control group, sampling weights and covariate adjustment). The figure is illustrative only and is not used for any correction.

### Source output `Supplementary_Figure_S2_bias_correction` — final manuscript Supplementary Figure S3 — 不同假设下的估计 / Estimates under different assumptions（v2, 2026-11-09 修订）

**中文图注**：（A）`log2(SII)` 每翻倍的分层与合并估计：2011 年前朴素 `==2` 组（替代疾病组；OR_S 为描述性分层 OR，对照组为该定义下所有非病例，不是「OA 相对于非 OA」的疾病效应）`OR_S = 1.022`（95% CI 0.946—1.103）、2011 年后组 `OR_D = 1.072`（0.947—1.213），另给出各期 harmonised 估计（2011 年前 1.132、2011 年后 1.072）与合并估计（朴素 `==2` 1.035、harmonised 1.100）。（B）不同假设下的估计：合并朴素 `==2`（1.035，实测）、按病例份额加权的**探索性数值分解**（1.037，近似量、无 CI，与实测相差 0.22%，仅作描述性核对）、未受编码翻转影响的 **参照估计**（2011 年后 harmonised，1.072，95% CI 0.947—1.213），以及基于**假设先验**的概率情景分析（Monte Carlo 中位 1.062，95% 模拟区间 0.943—1.256；**不是置信区间**，未重新拟合调查模型，也不提供可用于统计推断的校正估计）。Harmonised 定义是按周期协调后的自报 RA 操作性定义，不是临床真值。

**English legend**: (A) Stratum and pooled estimates per doubling of `log2(SII)`: `OR_S = 1.022` (95 % CI 0.946-1.103) from the pre-2011 naive `==2` group (substituted-disease group; OR_S is a descriptive stratum OR against all non-cases under that definition, not an OA-versus-non-OA disease effect), `OR_D = 1.072` (0.947-1.213) from the post-2011 group, plus era-specific harmonised estimates (pre-2011 1.132, post-2011 1.072) and pooled estimates (naive `==2` 1.035, harmonised 1.100). (B) Estimates under different assumptions: pooled naive `==2` (1.035, observed), an **exploratory numerical decomposition** weighted by case share (1.037, approximate, no CI; 0.22 % from the observed value, a descriptive check only), the **reference estimate** unaffected by the coding flip (post-2011 harmonised 1.072, 95 % CI 0.947-1.213), and a probabilistic **scenario analysis** with **assumed priors** (Monte Carlo median 1.062, 95 % simulation interval 0.943-1.256; **not a confidence interval**, the survey model was not refitted, and this is not a corrected estimate for inference). The harmonised definition is a cycle-harmonised operational definition of self-reported RA, not a clinical truth.

**图组总数 / Total**：24 个源文件（源标签 Figure 1–5、Supplementary Figure S1–S2 + Graphical abstract，各 PDF / PNG / TIFF；最终稿显示编号见文首映射）。2026-11-30 复核：24/24 PASS，无缺失、无截断；详见 `figure_qa_report.md`。

**复现脚本 / Reproduction script（B2+B3, v2）**：`02_code/R/bias_analysis_B2B3.R`（分层 OR；**log-OR 尺度的探索性数值分解，明示不是代数恒等式**；假设先验的 Monte Carlo 情景分析，产出 `03_results/tables/10_bias_B2_*.tsv`）→ `02_code/R/figures_bias.R`（生成补充图 S1 / S2 三格式，复用 `theme_pub.R`）。

