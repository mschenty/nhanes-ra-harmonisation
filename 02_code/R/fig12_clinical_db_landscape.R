# Figure 12. RA clinical-database x basic-database publication landscape,
# and the impact of the NHANES 2011 RA/OA response-code reversal.
# Input : clinical_db_screen/epmc_scan_v2_*.tsv, ra_definition_*.tsv
# Output: figures/Figure12_clinical_db_landscape.{pdf,png,tiff}
suppressPackageStartupMessages({
  library(ggplot2)
  library(cowplot)
  library(data.table)
  library(scales)
})
source("D:/WorkBuddy/2026-11-04-16-41-34/RA_MR/publication/theme_pub.R")

CDB <- "D:/WorkBuddy/2026-11-04-16-41-34/RA_MR/clinical_db_screen"
tr  <- fread(file.path(CDB, "epmc_scan_v2_trend.tsv"))
sm  <- fread(file.path(CDB, "epmc_scan_v2_summary.tsv"))
pv  <- fread(file.path(CDB, "ra_definition_prevalence.tsv"))
or  <- fread(file.path(CDB, "ra_definition_impact_OR.tsv"))

# ---- Panel A: 2018-2026 publication trend ----------------------------------
lab_tr <- c(
  ra_nhanes             = "RA + NHANES",
  ra_nhanes_omics       = "RA + NHANES + omics",
  ra_inflammatory_index = "RA + NHANES + inflam. index",
  ra_bone_omics         = "RA + bone + omics",
  ra_ultrasound_omics   = "RA + US + omics/biomarker"
)
col_tr <- c(
  ra_nhanes             = OI[["grey"]],
  ra_nhanes_omics       = OI[["vermil"]],
  ra_inflammatory_index = OI[["orange"]],
  ra_bone_omics         = OI[["green"]],
  ra_ultrasound_omics   = OI[["sky"]]
)
a <- copy(tr)
a$series <- unname(lab_tr[as.character(a$query_id)])
a <- a[!is.na(series)]
# 具名色板，避免 ggplot 按字母序重排 series 造成颜色错配
col_series <- setNames(unname(col_tr[names(lab_tr)]), unname(lab_tr))
pA <- ggplot(a, aes(x = year, y = pubmed_hits, colour = series, group = series)) +
  geom_line(linewidth = 0.65) +
  geom_point(size = 1.25) +
  scale_colour_manual(values = col_series, name = NULL) +
  scale_x_continuous(breaks = 2018:2026, labels = function(x) substr(as.character(x), 3, 4)) +
  scale_y_continuous(limits = c(0, 72), expand = c(0, 0)) +
  labs(x = "Year (20xx)", y = "PubMed hits / year",
       title = "A  Field-limited novelty scan (TITLE_ABS, SRC:MED)",
       caption = "RA + NHANES + omics: 0 papers through 2025, 6 in 2026") +
  theme_pub() +
  theme(legend.position = c(0.02, 0.98), legend.justification = c(0, 1),
        legend.key.size = unit(2.6, "mm"), legend.text = element_text(size = 5.9),
        legend.background = element_rect(fill = alpha("white", 0.82), colour = NA),
        plot.caption = element_text(size = 6.2, colour = OI[["vermil"]], hjust = 0))

# ---- Panel B: sparse vs crowded niches -------------------------------------
sel <- c("02_ra_nhanes_omics", "17_ra_bone_nhanes", "05_ra_inflammatory_index",
         "03_ra_nhanes_mr", "15_ra_ultrasound_ml", "20_ra_triangulation",
         "18_ra_bone_omics", "11_ra_mr_omics", "01_ra_nhanes",
         "22_ra_network_pharm", "10_ra_mr", "08_ra_geo_transcriptome",
         "13_ra_ultrasound")
short <- c(
  "02_ra_nhanes_omics" = "NHANES + omics",
  "17_ra_bone_nhanes" = "bone + NHANES",
  "05_ra_inflammatory_index" = "NHANES + inflam. index",
  "03_ra_nhanes_mr" = "NHANES + MR",
  "15_ra_ultrasound_ml" = "US + ML/AI",
  "20_ra_triangulation" = "integrative triangulation",
  "18_ra_bone_omics" = "bone + omics/MR",
  "11_ra_mr_omics" = "MR + omics/ML",
  "01_ra_nhanes" = "NHANES (any)",
  "22_ra_network_pharm" = "network pharmacology",
  "10_ra_mr" = "MR (any)",
  "08_ra_geo_transcriptome" = "GEO / transcriptome",
  "13_ra_ultrasound" = "ultrasound (any)"
)
b <- sm[query_id %in% sel]
b$lab <- unname(short[as.character(b$query_id)])
b <- b[order(pubmed_hits_total)]
b$idx <- seq_len(nrow(b))
b$zone <- cut(b$pubmed_hits_total, breaks = c(0, 10, 60, 300, Inf),
              labels = c("open (<10)", "sparse (10-60)",
                         "busy (60-300)", "crowded (>300)"))
zc <- c("open (<10)" = OI[["vermil"]], "sparse (10-60)" = OI[["orange"]],
        "busy (60-300)" = OI[["sky"]], "crowded (>300)" = OI[["grey"]])
# log10 轴不能用 geom_col（条基线 0 在 log 轴上为 -Inf，会被整条丢弃）
pB <- ggplot(b, aes(y = idx)) +
  geom_rect(aes(xmin = 3, xmax = pubmed_hits_total,
                ymin = idx - 0.33, ymax = idx + 0.33, fill = zone),
            colour = "black", linewidth = 0.22) +
  geom_text(aes(x = pubmed_hits_total * 1.18, label = pubmed_hits_total),
            hjust = 0, size = 2.1) +
  scale_fill_manual(values = zc, name = NULL) +
  scale_x_log10(limits = c(3, 11000), breaks = c(10, 100, 1000),
                labels = c("10", "100", "1000"), expand = c(0, 0)) +
  scale_y_continuous(breaks = b$idx, labels = b$lab, expand = c(0.02, 0)) +
  labs(x = "PubMed hits (log scale)", y = NULL,
       title = "B  Where the white space is (all years)") +
  theme_pub() +
  theme(legend.position = "bottom", legend.text = element_text(size = 5.8),
        legend.key.size = unit(2.2, "mm"),
        axis.text.y = element_text(size = 6.0))

# ---- Panel C: misclassification -------------------------------------------
c1 <- pv[era == "ALL" & definition %in%
           c("RA_harmonized", "RA_naive_code2", "RA_naive_code1", "OA_harmonized")]
cname <- c(RA_harmonized = "Harmonised\nRA", RA_naive_code2 = "Naive\n'code == 2'",
           RA_naive_code1 = "Naive\n'code == 1'", OA_harmonized = "Harmonised\nOA")
ccol <- c(RA_harmonized = OI[["blue"]], RA_naive_code2 = OI[["vermil"]],
          RA_naive_code1 = OI[["orange"]], OA_harmonized = OI[["grey"]])
c1$name <- unname(cname[as.character(c1$definition)])
c1$fill <- unname(ccol[as.character(c1$definition)])
c1$name <- factor(c1$name, levels = unname(cname))
pC <- ggplot(c1, aes(x = name, y = weighted_prevalence_pct)) +
  geom_col(aes(fill = fill), colour = "black", linewidth = 0.25, width = 0.66) +
  geom_text(aes(y = weighted_prevalence_pct + 0.32,
                label = sprintf("%.2f%%", weighted_prevalence_pct)), size = 2.2) +
  scale_fill_identity() +
  scale_y_continuous(limits = c(0, 13.2), expand = c(0, 0)) +
  labs(x = NULL, y = "Weighted prevalence (%)",
       title = "C  RA definition changes the phenotype") +
  annotate("text", x = 2.55, y = 11.9, size = 2.05, hjust = 0.5,
           colour = OI[["vermil"]],
           label = "Pre-2011 cycles: RA/OA labels are 100% swapped\nif one numeric rule is pooled across 2011") +
  theme_pub() +
  theme(axis.text.x = element_text(size = 6.0))

# ---- Panel D: effect-estimate attenuation ----------------------------------
d1 <- copy(or)
d1$scope2 <- factor(
  ifelse(grepl("^ALL", d1$scope), "2005-2018 pooled",
         ifelse(grepl("pre-flip", d1$scope), "2003-2010", "2011-2018")),
  levels = c("2005-2018 pooled", "2003-2010", "2011-2018"))
d1 <- d1[outcome %in% c("RA_harmonized", "RA_naive_code2", "RA_naive_code1")]
d1$def <- factor(d1$outcome,
                 levels = c("RA_naive_code1", "RA_naive_code2", "RA_harmonized"),
                 labels = c("Naive code==1", "Naive code==2", "Harmonised RA"))
d1$sig <- d1$p < 0.05
dcol <- c(`Harmonised RA` = OI[["blue"]], `Naive code==2` = OI[["vermil"]],
          `Naive code==1` = OI[["orange"]])
pD <- ggplot(d1, aes(x = OR_per_log2SII, y = def, colour = def)) +
  geom_vline(xintercept = 1, linetype = "dashed", colour = OI[["grey"]],
             linewidth = 0.4) +
  geom_errorbarh(aes(xmin = lo95, xmax = hi95), height = 0.22, linewidth = 0.42) +
  geom_point(size = 1.7) +
  facet_wrap(~scope2, ncol = 1, scales = "free_y") +
  scale_colour_manual(values = dcol, guide = "none") +
  scale_x_continuous(limits = c(0.86, 1.38), breaks = c(0.9, 1.0, 1.1, 1.2, 1.3)) +
  labs(x = "OR per log2(SII)  [survey-weighted]", y = NULL,
       title = "D  Misclassification biases the OR toward the null") +
  theme_pub() +
  theme(strip.text = element_text(size = 6.4),
        axis.text.y = element_text(size = 6.0),
        panel.spacing = unit(1.0, "mm"))

fig12 <- plot_grid(pA, pB, pC, pD, ncol = 2, align = "none",
                   rel_widths = c(1, 1), rel_heights = c(1, 1.12))
save_pub(fig12, "Figure12_clinical_db_landscape", width = 200, height = 150)
cat("DONE Figure12\n")
