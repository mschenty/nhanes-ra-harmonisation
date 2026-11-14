# Figure 13. Five-layer verification of the NHANES 2011 RA/OA response-code
# change, and why a local-data problem was ruled out.
# Input : clinical_db_screen/verify_*.tsv, ra_definition_prevalence.tsv
# Output: figures/Figure13_nhanes_verification.{pdf,png,tiff}
suppressPackageStartupMessages({
  library(ggplot2)
  library(cowplot)
  library(data.table)
  library(scales)
})
source("D:/WorkBuddy/2026-11-04-16-41-34/RA_MR/publication/theme_pub.R")

CDB <- "D:/WorkBuddy/2026-11-04-16-41-34/RA_MR/clinical_db_screen"
cb  <- fread(file.path(CDB, "verify_cdc_codebook_official.tsv"))
md5 <- fread(file.path(CDB, "verify_xpt_md5_comparison.tsv"))
cnt <- fread(file.path(CDB, "verify_official_vs_local_counts.tsv"))
pv  <- fread(file.path(CDB, "ra_definition_prevalence.tsv"))

cb$cycle_short <- substr(cb$cycle, 3, 4)
cb$cycle_short <- paste0(substr(cb$cycle, 3, 4), "-", substr(cb$cycle, 8, 9))
cb$suffix <- factor(cb$suffix, levels = LETTERS[3:10])

# ---- Panel A: official code map across eight cycles -------------------------
am <- rbind(
  cb[, .(suffix, cycle = cycle, variable = ra_type_var,
         code = "code 1", disease = ifelse(RA_code == 1, "RA", "OA"))],
  cb[, .(suffix, cycle = cycle, variable = ra_type_var,
         code = "code 2", disease = ifelse(RA_code == 2, "RA", "OA"))]
)
am$key <- paste(am$code, "=", am$disease)
col_dis <- c("RA" = OI[["vermil"]], "OA" = OI[["sky"]])
xlab <- setNames(paste0(LETTERS[3:10], "\n",
                        c("03", "05", "07", "09", "11", "13", "15", "17")),
                 levels(cb$suffix))
pA <- ggplot(am, aes(x = suffix, y = code, fill = disease)) +
  geom_tile(colour = "white", linewidth = 0.7, height = 0.86) +
  geom_text(aes(label = disease), size = 3.1, colour = "white", fontface = "bold") +
  geom_vline(xintercept = 4.5, linetype = "dashed", colour = OI[["black"]],
             linewidth = 0.45) +
  annotate("text", x = 4.35, y = 2.62, label = "2011-2012 flip", size = 2.0,
           hjust = 1, fontface = "bold", colour = OI[["vermil"]]) +
  coord_cartesian(ylim = c(0.5, 2.85), clip = "off") +
  scale_fill_manual(values = col_dis, name = NULL, guide = "none") +
  scale_x_discrete(labels = xlab) +
  labs(x = "Cycle (file letter / start year)", y = NULL,
       title = "A  CDC codebook: RA/OA codes by cycle",
       caption = "Type variable: MCQ190 (C-E) / MCQ191 (F) / MCQ195 (G-J)\nCDC note: categories changed, question unchanged") +
  theme_pub() +
  theme(axis.text.x = element_text(size = 6.3),
        axis.text.y = element_text(size = 6.3),
        plot.caption = element_text(size = 5.8),
        panel.grid.major = element_blank())

# ---- Panel B: hypothesis verdicts ------------------------------------------
hv <- data.table(
  hyp   = c("H1  local file corrupt / wrong version",
            "H2  local parsing / wrong variable",
            "H4  our harmonisation map reversed",
            "H3  official response-code change"),
  layer = c("L2  MD5 8/8 IDENTICAL", "L3  counts 8/8 match; SEQN",
            "L3  era-stratified identity", "L1+L4+L5  codebook, PDF, 3rd party"),
  verdict = c("EXCLUDED", "EXCLUDED", "EXCLUDED", "CONFIRMED"),
  y = 4:1
)
col_v <- c("EXCLUDED" = OI[["grey"]], "CONFIRMED" = OI[["vermil"]])
pB <- ggplot(hv, aes(x = 1, y = y)) +
  geom_tile(aes(fill = verdict), colour = "white", linewidth = 0.7,
            width = 0.50, height = 0.62) +
  geom_text(aes(x = 1, label = verdict), size = 1.85, colour = "white",
            fontface = "bold") +
  geom_text(aes(x = 1.32, label = hyp), hjust = 0, size = 2.25,
            colour = "black") +
  geom_text(aes(x = 1.32, y = y - 0.24, label = layer), hjust = 0, size = 1.95,
            colour = "grey30") +
  scale_fill_manual(values = col_v, guide = "none") +
  scale_y_continuous(limits = c(0.55, 4.65), breaks = NULL) +
  scale_x_continuous(limits = c(0.7, 4.2), breaks = NULL) +
  labs(x = NULL, y = NULL,
       title = "B  Hypothesis verdicts by evidence layer",
       caption = "Local-data explanations (H1, H2, H4) excluded") +
  theme_pub() +
  theme(axis.ticks = element_blank(), axis.line = element_blank(),
        panel.border = element_blank(), panel.grid.major = element_blank(),
        plot.caption = element_text(size = 5.8))

# ---- Panel C: official vs local counts, identity line ----------------------
cl <- rbind(
  cnt[, .(cycle, kind = "RA", official = official_RA_count, local = local_RA_count)],
  cnt[, .(cycle, kind = "OA", official = official_OA_count, local = local_OA_count)]
)
lim <- c(0, max(cl$official) * 1.08)
pC <- ggplot(cl, aes(x = official, y = local, colour = kind)) +
  geom_abline(slope = 1, intercept = 0, linetype = "dashed",
              colour = OI[["grey"]], linewidth = 0.4) +
  geom_point(size = 1.7, alpha = 0.85) +
  scale_colour_manual(values = c("RA" = OI[["vermil"]], "OA" = OI[["sky"]]),
                      name = NULL) +
  coord_equal(xlim = lim, ylim = lim, expand = FALSE) +
  labs(x = "CDC codebook count", y = "Local XPT count",
       title = "C  Official vs local counts (16 checks)",
       caption = "16/16 on identity line; 8/8 XPT MD5-identical") +
  theme_pub() +
  theme(legend.position = c(0.06, 0.94), legend.justification = c(0, 1),
        legend.key.size = unit(2.4, "mm"), legend.text = element_text(size = 6),
        plot.caption = element_text(size = 5.8))

# ---- Panel D: prevalence stability as internal validation ------------------
d <- pv[grepl("^RA_", definition) & era != "ALL"]
d$def <- factor(d$definition,
                levels = c("RA_harmonized", "RA_naive_code2", "RA_naive_code1"),
                labels = c("Harmonised", "Naive code==2", "Naive code==1"))
d$era2 <- factor(ifelse(grepl("2003", d$era), "2003-2010", "2011-2018"),
                 levels = c("2003-2010", "2011-2018"))
col_def <- c("Harmonised" = OI[["black"]],
             "Naive code==2" = OI[["vermil"]],
             "Naive code==1" = OI[["orange"]])
pD <- ggplot(d, aes(x = era2, y = weighted_prevalence_pct,
                    colour = def, group = def)) +
  geom_line(linewidth = 0.62) +
  geom_point(size = 1.9) +
  geom_text(aes(label = sprintf("%.2f", weighted_prevalence_pct)),
            vjust = -0.9, size = 1.9, show.legend = FALSE) +
  scale_colour_manual(values = col_def, name = NULL) +
  scale_y_continuous(limits = c(0, 15), breaks = c(0, 5, 10, 15),
                     expand = c(0, 0)) +
  labs(x = NULL, y = "Weighted RA prevalence (%)",
       title = "D  Prevalence stability check",
       caption = "Naive rules break at the 2011 questionnaire change") +
  theme_pub() +
  theme(legend.position = c(0.02, 0.98), legend.justification = c(0, 1),
        legend.key.size = unit(2.4, "mm"), legend.text = element_text(size = 5.7),
        plot.caption = element_text(size = 5.8),
        axis.text.x = element_text(size = 6.3))

# ---- assemble ---------------------------------------------------------------
top <- plot_grid(pA, pB, ncol = 2, rel_widths = c(1.02, 1.25),
                 labels = NULL, align = "h")
bot <- plot_grid(pC, pD, ncol = 2, rel_widths = c(1, 1.25),
                 labels = NULL, align = "h")
p <- plot_grid(top, bot, ncol = 1, rel_heights = c(1, 1))
save_pub(p, "Figure13_nhanes_verification", width = 180, height = 140)
