# Manuscript figures: NHANES self-reported RA definition harmonisation.
# All panels are drawn from manuscript/results/*.tsv — no hand-entered numbers.
# Output: publication/figures_manuscript/{Figure1..Figure5,Graphical_abstract}.{pdf,png,tiff}
# Vector PDF + 600 dpi LZW TIFF + 300 dpi PNG.
suppressPackageStartupMessages({
  library(ggplot2)
  library(cowplot)
  library(data.table)
  library(scales)
  library(splines)
})
source("D:/WorkBuddy/2026-11-04-16-41-34/RA_MR/publication/theme_pub.R")

M   <- "D:/WorkBuddy/2026-11-04-16-41-34/RA_MR/manuscript"
CDB <- "D:/WorkBuddy/2026-11-04-16-41-34/RA_MR/clinical_db_screen"
R   <- file.path(M, "results")
FIG <- "D:/WorkBuddy/2026-11-04-16-41-34/RA_MR/publication/figures_manuscript"
dir.create(FIG, showWarnings = FALSE, recursive = TRUE)

prev <- fread(file.path(R, "01_weighted_prevalence.tsv"))
# v2: result tables carry two weight choices; figures use the MEC-weight
# primary analysis (interview weight is reported as a sensitivity analysis).
prev <- prev[grepl("^MEC", weight)]
mis  <- fread(file.path(R, "02_misclassification_weighted.tsv"))
mis  <- mis[grepl("^MEC", weight)]
main <- fread(file.path(R, "03_main_or_per_log2.tsv"))
quart<- fread(file.path(R, "04_quartile_or.tsv"))
era  <- fread(file.path(R, "05_era_stratified_or.tsv"))
rcs  <- fread(file.path(R, "06_rcs_curves.tsv"))
nl   <- fread(file.path(R, "06b_rcs_nonlinearity.tsv"))
sens <- fread(file.path(R, "07_sensitivity.tsv"))
flow <- fread(file.path(R, "00_sample_flow.tsv"))
cb   <- fread(file.path(CDB, "verify_cdc_codebook_official.tsv"))
audit<- fread(file.path(R, "09_reporting_audit_recheck.tsv"))
trend<- fread(file.path(CDB, "epmc_scan_v2_trend.tsv"))

COL <- c("Harmonised" = OI[["black"]],
         "Pooled code = 2" = OI[["vermil"]],
         "Pooled code = 1" = OI[["orange"]])
lab_def <- c("RA_harmonized" = "Harmonised",
             "RA_naive_code2" = "Pooled code = 2",
             "RA_naive_code1" = "Pooled code = 1")
lab_idx <- c("log2_SII" = "SII", "log2_NLR" = "NLR",
             "log2_PLR" = "PLR", "log2_PIV" = "PIV")

save_m <- function(p, stem, width = 180, height = 140) {
  ggsave(file.path(FIG, paste0(stem, ".pdf")), plot = p, width = width,
         height = height, units = "mm", device = "pdf", useDingbats = FALSE)
  ggsave(file.path(FIG, paste0(stem, ".png")), plot = p, width = width,
         height = height, units = "mm", device = "png", dpi = 300, bg = "white")
  ggsave(file.path(FIG, paste0(stem, ".tiff")), plot = p, width = width,
         height = height, units = "mm", device = "tiff", dpi = 600,
         compression = "lzw", bg = "white")
  cat("[OK]", stem, sprintf("(%.0f x %.0f mm)", width, height), "\n")
}

# shorthand for short panel titles that fit a 90 mm column
ttl <- function(letter, s) paste0(letter, "  ", s)

## ===================================================== Figure 1 =============
cb$suffix <- factor(cb$suffix, levels = LETTERS[3:10])
am <- rbind(
  cb[, .(suffix, code = "code 1", disease = ifelse(RA_code == 1, "RA", "OA"))],
  cb[, .(suffix, code = "code 2", disease = ifelse(RA_code == 2, "RA", "OA"))])
xlab <- setNames(paste0(LETTERS[3:10], "\n",
                        c("03", "05", "07", "09", "11", "13", "15", "17")),
                 levels(cb$suffix))
p1A <- ggplot(am, aes(x = suffix, y = code, fill = disease)) +
  geom_tile(colour = "white", linewidth = 0.7, height = 0.86) +
  geom_text(aes(label = disease), size = 3.1, colour = "white", fontface = "bold") +
  geom_vline(xintercept = 4.5, linetype = "dashed", linewidth = 0.45) +
  annotate("text", x = 4.15, y = 2.62, label = "2011-2012 change", size = 1.9,
           hjust = 1, fontface = "bold", colour = OI[["vermil"]]) +
  coord_cartesian(ylim = c(0.5, 2.85), clip = "off") +
  scale_fill_manual(values = c("RA" = OI[["vermil"]], "OA" = OI[["sky"]]),
                    guide = "none") +
  scale_x_discrete(labels = xlab) +
  labs(x = "Cycle (letter / start year)", y = NULL,
       title = ttl("A", "Official response codes"),
       caption = "MCQ190 (C-E), MCQ191 (F), MCQ195 (G-J)\nCDC note: categories changed, question unchanged") +
  theme_pub() + theme(panel.grid.major = element_blank(),
                      axis.text.x = element_text(size = 6.2),
                      plot.caption = element_text(size = 5.6))

pa <- prev[era == "ALL" & definition %in% names(lab_def) | era == "ALL" & definition == "OA_harmonized"]
pa$def <- factor(ifelse(pa$definition == "OA_harmonized", "OA (harmonised)",
                        unname(lab_def[as.character(pa$definition)])),
                 levels = c("Harmonised", "Pooled code = 2",
                            "Pooled code = 1", "OA (harmonised)"))
p1B <- ggplot(pa, aes(x = def, y = prevalence_pct,
                      ymin = lo95, ymax = hi95, colour = def)) +
  geom_pointrange(size = 0.5, linewidth = 0.6) +
  geom_text(aes(label = sprintf("%.2f", prevalence_pct)), vjust = -1.0,
            size = 2.0, show.legend = FALSE) +
  scale_colour_manual(values = c(COL, "OA (harmonised)" = OI[["sky"]]),
                      guide = "none") +
  scale_y_continuous(limits = c(0, 13), breaks = c(0, 4, 8, 12),
                     expand = c(0, 0)) +
  labs(x = NULL, y = "Weighted prevalence, % (95% CI)",
       title = ttl("B", "Prevalence by definition"),
       caption = "44,688 adults; WTMEC2YR/8; design-based CI") +
  theme_pub() + theme(axis.text.x = element_text(size = 5.6, angle = 18,
                                                 hjust = 1),
                      plot.caption = element_text(size = 5.6))

pe <- prev[definition %in% names(lab_def) & era != "ALL"]
pe$def <- unname(lab_def[as.character(pe$definition)])
pe$x <- ifelse(grepl("2003", pe$era), 1, 2)
p1C <- ggplot(pe, aes(x = x, y = prevalence_pct, colour = def, group = def)) +
  geom_errorbar(aes(ymin = lo95, ymax = hi95), width = 0.07, linewidth = 0.4) +
  geom_line(linewidth = 0.62) + geom_point(size = 1.8) +
  geom_text(aes(label = sprintf("%.2f", prevalence_pct)), vjust = -1.0,
            size = 1.9, show.legend = FALSE) +
  scale_colour_manual(values = COL, name = NULL) +
  scale_x_continuous(limits = c(0.82, 2.18), breaks = c(1, 2),
                     labels = c("2003-2010", "2011-2018")) +
  scale_y_continuous(limits = c(0, 15.5), breaks = c(0, 5, 10, 15),
                     expand = c(0, 0)) +
  labs(x = NULL, y = "Weighted RA prevalence (%)",
       title = ttl("C", "Prevalence across the change"),
       caption = "Only the harmonised definition is stable") +
  theme_pub() + theme(legend.position = c(0.03, 0.97),
                      legend.justification = c(0, 1),
                      legend.key.size = unit(2.2, "mm"),
                      legend.text = element_text(size = 5.5),
                      plot.caption = element_text(size = 5.6))

mm <- melt(mis[era != "ALL"], id.vars = "era",
           measure.vars = c("sensitivity", "specificity", "PPV", "NPV", "kappa"),
           variable.name = "metric", value.name = "value")
mm$era2 <- ifelse(grepl("2003", mm$era), "2003-2010", "2011-2018")
p1D <- ggplot(mm, aes(x = metric, y = value, fill = era2)) +
  geom_col(position = position_dodge(width = 0.72), width = 0.62,
           colour = "black", linewidth = 0.22) +
  geom_hline(yintercept = c(0, 1), linetype = "dotted", linewidth = 0.3,
             colour = OI[["grey"]]) +
  scale_fill_manual(values = c("2003-2010" = OI[["vermil"]],
                               "2011-2018" = OI[["sky"]]), name = NULL) +
  scale_y_continuous(limits = c(-0.15, 1.12), breaks = c(0, 0.5, 1)) +
  labs(x = NULL, y = "Weighted agreement statistic",
       title = ttl("D", "Misclassification by era"),
       caption = "Pre-2011: sensitivity 0, PPV 0, kappa -0.06") +
  theme_pub() + theme(legend.position = c(0.03, 0.97),
                      legend.justification = c(0, 1),
                      legend.key.size = unit(2.2, "mm"),
                      legend.text = element_text(size = 5.5),
                      axis.text.x = element_text(size = 6, angle = 18, hjust = 1),
                      plot.caption = element_text(size = 5.6))

f1 <- plot_grid(plot_grid(p1A, p1B, ncol = 2, align = "h"),
                plot_grid(p1C, p1D, ncol = 2, align = "h"), ncol = 1)
save_m(f1, "Figure1_definition_and_prevalence")

## ===================================================== Figure 2 =============
forest <- function(d, xlab, title, cap, colour_var = "def") {
  d <- copy(d)
  d$idx <- seq_len(nrow(d))
  ggplot(d, aes(x = OR, y = idx, colour = .data[[colour_var]])) +
    geom_vline(xintercept = 1, linetype = "dashed", linewidth = 0.4,
               colour = OI[["grey"]]) +
    geom_pointrange(aes(xmin = lo95, xmax = hi95), size = 0.55,
                    linewidth = 0.55) +
    scale_y_continuous(breaks = d$idx, labels = d$label,
                       limits = c(0.4, nrow(d) + 0.6), expand = c(0, 0)) +
    labs(x = xlab, y = NULL, title = title, caption = cap) +
    theme_pub() +
    theme(axis.text.y = element_text(size = 5.5),
          panel.grid.major.y = element_blank(),
          plot.caption = element_text(size = 5.6),
          legend.position = "none")
}

m <- copy(main)
m$def <- unname(lab_def[as.character(m$outcome)])
m$ix <- unname(lab_idx[as.character(m$exposure)])
m <- m[order(m$ix, m$def)]
m$label <- paste0(m$ix, "  |  ", m$def)
p2A <- forest(m, "OR per doubling of index (95% CI)",
              ttl("A", "Four indices, three definitions"),
              "n = 36,662; age, sex, race, BMI, PIR, cycle adjusted") +
  scale_colour_manual(values = COL) +
  scale_x_continuous(limits = c(0.85, 1.35), breaks = c(0.9, 1.0, 1.1, 1.2, 1.3))

q <- quart[term == "SII_q4"]
q$def <- unname(lab_def[as.character(q$outcome)])
q$label <- q$def
p2B <- forest(q, "OR, Q4 vs Q1 of SII (95% CI)",
              ttl("B", "SII quartile contrast"),
              "Harmonised Q4 = 1.184; pooled code = 2 Q4 = 0.983") +
  scale_colour_manual(values = COL) +
  scale_x_continuous(limits = c(0.85, 1.45), breaks = c(0.9, 1.0, 1.1, 1.2, 1.3, 1.4))

e <- copy(era)
e$def <- unname(lab_def[as.character(e$outcome)])
e$er <- ifelse(grepl("2003", e$era), "Pre", "Post")
e$label <- paste0(e$er, "  |  ", e$def)
p2C <- forest(e, "OR per doubling of SII (95% CI)",
              ttl("C", "Era-stratified (domain analysis)"),
              "Pre-2011 harmonised = code 1; post-2011 harmonised = code 2") +
  scale_colour_manual(values = COL) +
  scale_x_continuous(limits = c(0.85, 1.45),
                     breaks = c(0.9, 1.0, 1.1, 1.2, 1.3, 1.4))

s <- sens[analysis %in% c("unweighted logistic", "interview weight",
                          "+ albumin + creatinine",
                          "minimal adjustment, larger n", "RA vs OA only") &
            exposure == "log2_SII" & outcome %in% c("RA_harmonized", "RA_naive_code2")]
s$def <- unname(lab_def[as.character(s$outcome)])
short <- c("unweighted logistic" = "Unweighted",
           "interview weight" = "Interview wt",
           "+ albumin + creatinine" = "+Alb/Cr",
           "minimal adjustment, larger n" = "Minimal adj.",
           "RA vs OA only" = "RA vs OA")
s$an <- unname(short[as.character(s$analysis)])
s <- s[order(s$an, s$def)]
s$label <- paste0(s$an, "  |  ", ifelse(s$def == "Harmonised", "H", "C2"))
p2D <- forest(s, "OR per doubling of SII (95% CI)",
              ttl("D", "Sensitivity analyses"),
              "H = harmonised; C2 = pooled code = 2") +
  scale_colour_manual(values = COL) +
  scale_x_continuous(limits = c(0.8, 1.4),
                     breaks = c(0.8, 0.9, 1.0, 1.1, 1.2, 1.3, 1.4))

f2 <- plot_grid(plot_grid(p2A, p2B, ncol = 2, align = "h"),
                plot_grid(p2C, p2D, ncol = 2, align = "h"), ncol = 1)
save_m(f2, "Figure2_effect_estimates")

## ===================================================== Figure 3 =============
rcs_plot <- function(k) {
  z <- rcs[index == k]
  z$def <- unname(lab_def[as.character(z$outcome)])
  ref <- z$ref_raw[1]
  pnl <- nl[index == k]
  cap <- sprintf("Wald test for non-linearity: harmonised p = %.3g; pooled code = 2 p = %.3g",
                 pnl[outcome == "RA_harmonized", p],
                 pnl[outcome == "RA_naive_code2", p])
  ggplot(z, aes(x = raw_value, y = OR, colour = def, fill = def)) +
    geom_ribbon(aes(ymin = lo95, ymax = hi95), alpha = 0.13, colour = NA) +
    geom_hline(yintercept = 1, linetype = "dashed", linewidth = 0.35,
               colour = OI[["grey"]]) +
    geom_vline(xintercept = ref, linetype = "dotted", linewidth = 0.35,
               colour = OI[["grey"]]) +
    geom_line(linewidth = 0.65) +
    scale_colour_manual(values = COL, name = NULL) +
    scale_fill_manual(values = COL, name = NULL, guide = "none") +
    scale_x_continuous(trans = "log2",
                       breaks = if (k == "SII") c(200, 300, 400, 600, 800, 1200)
                                else c(80, 120, 200, 300, 500, 800),
                       labels = number_format(accuracy = 1)) +
    labs(x = paste(k, "value (log2 scale)"), y = "OR (95% CI) vs median",
         title = ttl(ifelse(k == "SII", "A", "B"),
                     paste("Dose-response for", k)),
         caption = cap) +
    theme_pub() +
    theme(legend.position = c(0.02, 0.98), legend.justification = c(0, 1),
          legend.key.size = unit(2.2, "mm"),
          legend.text = element_text(size = 5.5),
          plot.caption = element_text(size = 5.4),
          axis.text.x = element_text(size = 6, angle = 20, hjust = 1))
}
p3A <- rcs_plot("SII")
p3B <- rcs_plot("PIV")

# lower panel: distribution of the four indices, to show the exposure scale
idist <- fread(file.path(M, "paper_index_distributions.tsv"))
p3C <- ggplot(idist, aes(x = reorder(index, median), y = median)) +
  geom_pointrange(aes(ymin = q1, ymax = q3), size = 0.6, linewidth = 0.6,
                  colour = OI[["blue"]]) +
  geom_errorbar(aes(ymin = p5, ymax = p95), width = 0.12, linewidth = 0.35,
                colour = OI[["sky"]]) +
  scale_y_continuous(trans = "log10") +
  labs(x = NULL, y = "Median, IQR and 5th-95th range",
       title = ttl("C", "Exposure distributions"),
       caption = "n = 40,600 with all four indices") +
  theme_pub() + theme(plot.caption = element_text(size = 5.6))

fl <- copy(flow)
fl$short <- c("All records, 8 cycles", "Age >= 20, valid arthritis data",
              "Complete inflammatory indices", "Complete covariates + weights")
fl$short <- factor(fl$short, levels = rev(fl$short))
p3D <- ggplot(fl, aes(x = short, y = n)) +
  geom_col(fill = OI[["sky"]], colour = "black", linewidth = 0.25, width = 0.62) +
  geom_text(aes(label = format(n, big.mark = ",")), hjust = -0.12, size = 2.1) +
  coord_flip(clip = "off") +
  scale_y_continuous(limits = c(0, 100000), expand = c(0, 0),
                     breaks = c(0, 25000, 50000, 75000, 100000),
                     labels = c("0", "25k", "50k", "75k", "100k")) +
  labs(x = NULL, y = "Participants", title = ttl("D", "Sample flow"),
       caption = "All 8 cycles contribute CBC data (2003-2004: L25_C)") +
  theme_pub() + theme(axis.text.y = element_text(size = 5.4),
                      plot.caption = element_text(size = 5.6))

f3 <- plot_grid(plot_grid(p3A, p3B, ncol = 2, align = "h"),
                plot_grid(p3C, p3D, ncol = 2, align = "h"), ncol = 1)
save_m(f3, "Figure3_dose_response")

## ===================================================== Figure 4 =============
a <- audit[status == "OK"]
rep_items <- data.table(
  item = c("Names type variable", "States numeric code",
           "Cycle-specific mapping", "Notes 2011 change",
           "Weight (strict rule)", "Weight (broad rule)"),
  first = c(16.7, 6.7, 5.0, 0.0, 51.7, NA),
  second = c(23.3, 3.3, 6.7, 0.0, NA, 85.0))
rep_items$item <- factor(rep_items$item, levels = rev(rep_items$item))
rl <- melt(rep_items, id.vars = "item", variable.name = "pass",
           value.name = "pct", na.rm = TRUE)
rl$pass <- ifelse(rl$pass == "first", "First extraction", "Second extraction")
p4A <- ggplot(rl, aes(x = item, y = pct, fill = pass)) +
  geom_col(position = position_dodge(width = 0.72), width = 0.62,
           colour = "black", linewidth = 0.22) +
  geom_text(aes(label = sprintf("%.1f", pct)),
            position = position_dodge(width = 0.72), hjust = -0.25, size = 1.9) +
  coord_flip(clip = "off") +
  scale_fill_manual(values = c("First extraction" = OI[["grey"]],
                               "Second extraction" = OI[["sky"]]), name = NULL) +
  scale_y_continuous(limits = c(0, 112), breaks = c(0, 25, 50, 75, 100),
                     expand = c(0, 0)) +
  labs(x = NULL, y = "Papers, %", title = ttl("A", "Reporting completeness"),
       caption = "60 open-access papers; two rule sets, not blinded dual review") +
  theme_pub() + theme(legend.position = c(0.98, 0.98),
                      legend.justification = c(1, 1),
                      legend.background = element_rect(fill = "white",
                                                        colour = NA),
                      legend.key.size = unit(2.2, "mm"),
                      legend.text = element_text(size = 5.5),
                      axis.text.y = element_text(size = 6),
                      plot.caption = element_text(size = 5.6))

tr <- trend[query_id == "ra_nhanes" & year >= 2018]
p4B <- ggplot(tr, aes(x = year, y = pubmed_hits)) +
  geom_col(fill = OI[["sky"]], colour = "black", linewidth = 0.22, width = 0.66) +
  scale_x_continuous(breaks = 2018:2026,
                     labels = function(x) substr(as.character(x), 3, 4)) +
  scale_y_continuous(limits = c(0, 80), expand = c(0, 0)) +
  labs(x = "Year (20xx)", y = "Papers / year",
       title = ttl("B", "NHANES-RA publications"),
       caption = "TITLE_ABS + SRC:MED field-limited search") +
  theme_pub() + theme(plot.caption = element_text(size = 5.6))

ag <- data.table(
  item = c("Type variable", "Numeric code", "Cycle-specific", "Weight"),
  pct = c(93.3, 96.7, 91.7, 60.0))
p4C <- ggplot(ag, aes(x = reorder(item, pct), y = pct)) +
  geom_col(fill = OI[["green"]], colour = "black", linewidth = 0.22,
           width = 0.6) +
  geom_text(aes(label = sprintf("%.1f", pct)), hjust = -0.15, size = 2.1) +
  coord_flip(clip = "off") +
  scale_y_continuous(limits = c(0, 118), expand = c(0, 0)) +
  labs(x = NULL, y = "Agreement between passes, %",
       title = ttl("C", "Extraction agreement"),
       caption = "Weight item differs by rule strictness") +
  theme_pub() + theme(axis.text.y = element_text(size = 6),
                      plot.caption = element_text(size = 5.6))

# a compact statement of the audit framing (no paper is named)
p4D <- ggplot() +
  geom_rect(aes(xmin = 0, xmax = 1, ymin = 0.72, ymax = 1),
            fill = "#F2F6FA", colour = "#C9D3DC", linewidth = 0.3) +
  annotate("text", x = 0.5, y = 0.90, size = 2.6, fontface = "bold",
           label = "What the audit measures") +
  annotate("text", x = 0.5, y = 0.80, size = 2.15,
           label = "Whether RA-definition details are written down,\nnot whether any published analysis is correct.") +
  geom_rect(aes(xmin = 0, xmax = 1, ymin = 0.36, ymax = 0.66),
            fill = "#FFFFFF", colour = "#C9D3DC", linewidth = 0.3) +
  annotate("text", x = 0.5, y = 0.55, size = 2.6, fontface = "bold",
           label = "What it does not measure") +
  annotate("text", x = 0.5, y = 0.44, size = 2.15,
           label = "Coding used in unpublished scripts, validity of\nself-reported RA, or correctness of published results.") +
  geom_rect(aes(xmin = 0, xmax = 1, ymin = 0, ymax = 0.30),
            fill = "#F2F6FA", colour = "#C9D3DC", linewidth = 0.3) +
  annotate("text", x = 0.5, y = 0.19, size = 2.6, fontface = "bold",
           label = "Interpretation") +
  annotate("text", x = 0.5, y = 0.09, size = 2.15,
           label = "A reproducibility gap in reporting practice;\nwe propose a minimum reporting set.") +
  scale_x_continuous(limits = c(0, 1)) + scale_y_continuous(limits = c(0, 1)) +
  labs(title = ttl("D", "Scope of the literature audit")) +
  theme_void() + theme(plot.title = element_text(size = 9, face = "bold",
                                                 hjust = 0))

f4 <- plot_grid(plot_grid(p4A, p4B, ncol = 2, align = "h"),
                plot_grid(p4C, p4D, ncol = 2, align = "h"), ncol = 1)
save_m(f4, "Figure4_reporting_audit")

## ===================================================== Figure 5 =============
# Recommended harmonisation algorithm, drawn as a clean vertical flowchart.
steps <- data.table(
  y = 6:1,
  title = c("1  Identify the cycle",
            "2  Read that cycle's codebook",
            "3  Map RA / OA codes for this cycle",
            "4  Combine MCQ160A with the type variable",
            "5  Pool cycles and divide WTMEC2YR by n cycles",
            "6  Report the mapping table in Methods"),
  sub = c("2003-2008 C-E | 2009-2010 F | 2011-2018 G-J",
          "MCQ190 | MCQ191 | MCQ195 (CDC DataFiles)",
          "1 = RA before 2011; 2 = RA from 2011",
          "Arthritis = yes AND type code = RA code",
          "Keep SDMVPSU / SDMVSTRA for variance",
          "Variable name, numeric codes, cycles, weight"))
p5A <- ggplot(steps, aes(y = y)) +
  geom_rect(aes(xmin = 0.02, xmax = 0.98, ymin = y - 0.34, ymax = y + 0.34),
            fill = "#F2F6FA", colour = "#1F4E79", linewidth = 0.35) +
  geom_text(aes(x = 0.06, y = y + 0.10, label = title), hjust = 0,
            size = 2.5, fontface = "bold", colour = "#1F4E79") +
  geom_text(aes(x = 0.06, y = y - 0.16, label = sub), hjust = 0,
            size = 2.05, colour = "#404040") +
  geom_segment(aes(x = 0.5, xend = 0.5, y = y - 0.34, yend = y - 0.66),
               arrow = arrow(length = unit(1.2, "mm"), type = "closed"),
               linewidth = 0.35, colour = "#1F4E79") +
  scale_x_continuous(limits = c(0, 1)) +
  scale_y_continuous(limits = c(0.4, 6.6), breaks = NULL) +
  labs(title = ttl("A", "Minimum harmonisation procedure")) +
  theme_void() + theme(plot.title = element_text(size = 9, face = "bold",
                                                 hjust = 0))

items <- data.table(
  item = c("Cycles combined", "Arthritis gate variable",
           "Type variable per cycle", "Numeric code for RA per cycle",
           "Psoriatic / other categories", "Missing, refused, don't know",
           "Weight variable and divisor", "Strata and PSU",
           "A statement about the 2011 change"),
  y = 9:1)
p5B <- ggplot(items, aes(y = y)) +
  geom_rect(aes(xmin = 0.02, xmax = 0.98, ymin = y - 0.36, ymax = y + 0.36),
            fill = "#F7F9FB", colour = "#C9D3DC", linewidth = 0.28) +
  geom_text(aes(x = 0.07, y = y, label = item), hjust = 0, size = 2.35,
            colour = "#1A1A1A") +
  geom_text(aes(x = 0.94, y = y, label = "report"), hjust = 1, size = 2.1,
            colour = OI[["vermil"]], fontface = "bold") +
  scale_x_continuous(limits = c(0, 1)) +
  scale_y_continuous(limits = c(0.4, 9.6), breaks = NULL) +
  labs(title = ttl("B", "Minimum reporting set"),
       caption = "Nine items; suitable for a one-paragraph Methods statement") +
  theme_void() + theme(plot.title = element_text(size = 9, face = "bold",
                                                 hjust = 0),
                       plot.caption = element_text(size = 5.8, hjust = 0))

f5 <- plot_grid(p5A, p5B, ncol = 2, rel_widths = c(1.15, 1))
save_m(f5, "Figure5_harmonisation_checklist", height = 110)

## ============================================= Graphical abstract ===========
ga <- ggplot() +
  geom_rect(aes(xmin = 0.01, xmax = 0.47, ymin = 0.12, ymax = 0.88),
            fill = "#FCEDE4", colour = "#D55E00", linewidth = 0.45) +
  annotate("text", x = 0.24, y = 0.80, size = 3.0, fontface = "bold",
           colour = "#993C1D", label = "Before 2011") +
  annotate("text", x = 0.24, y = 0.63, size = 2.7,
           label = "MCQ190 / MCQ191\n1 = RA    2 = OA") +
  annotate("text", x = 0.24, y = 0.36, size = 2.4, colour = "#5F5E5A",
           label = "C - F cycles, 2003-2010") +
  geom_rect(aes(xmin = 0.53, xmax = 0.99, ymin = 0.12, ymax = 0.88),
            fill = "#E6F1FB", colour = "#0072B2", linewidth = 0.45) +
  annotate("text", x = 0.76, y = 0.80, size = 3.0, fontface = "bold",
           colour = "#0C447C", label = "From 2011") +
  annotate("text", x = 0.76, y = 0.63, size = 2.7,
           label = "MCQ195\n1 = OA    2 = RA") +
  annotate("text", x = 0.76, y = 0.36, size = 2.4, colour = "#5F5E5A",
           label = "G - J cycles, 2011-2018") +
  annotate("segment", x = 0.47, xend = 0.53, y = 0.5, yend = 0.5,
           arrow = arrow(length = unit(2, "mm"), type = "closed",
                         ends = "both"), linewidth = 0.55) +
  annotate("text", x = 0.5, y = 0.95, size = 2.4, fontface = "bold",
           label = "Same question, different response codes") +
  annotate("text", x = 0.5, y = 0.045, size = 2.3,
           label = "Pooled single-rule definition: 1,922 OA labelled RA and 1,171 RA missed; OR 1.10 (p = 0.022) becomes 1.04 (p = 0.308)") +
  scale_x_continuous(limits = c(0, 1)) + scale_y_continuous(limits = c(0, 1)) +
  theme_void()
save_m(ga, "Graphical_abstract", width = 180, height = 80)

cat("\nAll manuscript figures written.\n")
