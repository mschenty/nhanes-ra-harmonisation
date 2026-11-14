# Publication-grade figures 6 & 7 (v2).
# All numbers are read from manuscript/results/bias/*.tsv -- none hand-entered.
# v2: the weighted combination of stratum-specific ORs is presented ONLY as a
# schematic / exploratory numerical decomposition, NOT as an algebraic
# identity and NOT as a bias-correction proof (OR non-collapsibility).
# Output: publication/figures_manuscript/{Figure6,Figure7}.{pdf,png,tiff}
suppressPackageStartupMessages({
  library(ggplot2)
  library(cowplot)
  library(data.table)
  library(scales)
})
source("D:/WorkBuddy/2026-11-04-16-41-34/RA_MR/publication/theme_pub.R")

M   <- "D:/WorkBuddy/2026-11-04-16-41-34/RA_MR/manuscript"
RB  <- file.path(M, "results", "bias")
FIG <- "D:/WorkBuddy/2026-11-04-16-41-34/RA_MR/publication/figures_manuscript"
dir.create(FIG, showWarnings = FALSE, recursive = TRUE)

surf  <- fread(file.path(RB, "B2_substitution_surface.tsv"))
bound <- fread(file.path(RB, "B2_surface_null_boundary.tsv"))
strat <- fread(file.path(RB, "B2_stratified_OR.tsv"))
mixt  <- fread(file.path(RB, "B2_mixture_identity.tsv"))
pb    <- fread(file.path(RB, "B3_probabilistic_bias_analysis.tsv"))

gv <- function(k) mixt[quantity == k, value]
gp <- function(k) pb[param == k, value]
gs <- function(k) strat[group == k]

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

OR_D    <- gv("pooled_harmonised_OR")
w_obs   <- gv("wt_share_substituted_w")
orS_obs <- exp(gv("log_OR_OA"))
mix_or  <- gv("decomposition_OR_weighted")
pooled  <- gs("pooled naive code2")
ref     <- gs("harmonised RA (post-flip, coding-artefact-free reference)")

## ------------------------------------------------------- Figure 6: schematic
fig6 <- ggplot(surf, aes(x = orS, y = w, fill = or_obs)) +
  geom_tile() +
  geom_line(data = bound, aes(x = orS, y = f_null), inherit.aes = FALSE,
            colour = "black", linewidth = 0.6, linetype = "22") +
  scale_fill_gradient2(low = OI[["blue"]], mid = "#F7F7F7", high = OI[["vermil"]],
                       midpoint = 1, name = "Schematic\nOR",
                       limits = c(0.5, 1.8), oob = squish) +
  annotate("point", x = orS_obs, y = w_obs, size = 2.4, shape = 21,
           fill = "black", colour = "white") +
  annotate("text", x = 1.16, y = w_obs + 0.10, size = 2.3, hjust = 0,
           label = sprintf("illustrative\n(OR_S = %.3f, w = %.3f)", orS_obs, w_obs),
           colour = "black") +
  labs(x = "OR of substituted disease (OR_S)",
       y = "Share of substituted cases among captured (w)",
       title = "Schematic: pooled OR under disease substitution",
       subtitle = sprintf("log(OR_obs) = w*log(OR_S) + (1-w)*log(OR_D); OR_D = %.3f (fixed schematic target)", OR_D)) +
  coord_cartesian(xlim = c(0.5, 1.8), expand = FALSE) +
  scale_x_continuous(breaks = seq(0.5, 1.8, 0.3)) +
  theme_pub() +
  theme(legend.position = "right", legend.key.height = unit(10, "mm"),
        plot.subtitle = element_text(size = 6.4),
        plot.caption = element_text(size = 5.6)) +
  labs(caption = "Illustrative weighting only; a pooled OR is not an algebraic average of stratum ORs.")
save_m(fig6, "Figure6_bias_surface", 180, 120)

## ------------------------------------------------------- Figure 7: estimates
short_lab <- c(
  "OR_OA (pre-flip naive code2, substituted disease)" =
    "OR_S  pre-2011 naive (substituted)",
  "OR_RA (post-flip naive code2)" = "OR_D  post-2011 naive",
  "harmonised RA (pre-flip)" = "Harmonised RA, pre-2011",
  "harmonised RA (post-flip, coding-artefact-free reference)" =
    "Harmonised RA, post-2011 (reference)",
  "pooled naive code2" = "Pooled naive",
  "pooled harmonised" = "Pooled harmonised")

fp <- data.table(
  group = unname(short_lab[as.character(strat$group)]),
  OR = strat$OR, lo = strat$lo95, hi = strat$hi95,
  type = c("substituted", "target", "target", "reference", "mixture", "target"))
fp[, group := factor(group, levels = rev(group))]
pa <- ggplot(fp, aes(x = OR, y = group)) +
  geom_vline(xintercept = 1, colour = "grey60", linetype = "dashed", linewidth = 0.4) +
  geom_errorbarh(aes(xmin = lo, xmax = hi), height = 0.28, colour = "grey30",
                 linewidth = 0.5) +
  geom_point(aes(colour = type), size = 2.6) +
  scale_colour_manual(values = c(substituted = OI[["vermil"]], target = OI[["blue"]],
                                 reference = OI[["green"]], mixture = OI[["grey"]])) +
  labs(x = "Odds ratio (per doubling of SII)", y = NULL,
       title = "A  Stratum-specific and pooled estimates") +
  coord_cartesian(xlim = c(0.85, 1.40)) +
  theme_pub() + theme(legend.position = "none")

pc <- data.table(
  label = c("Pooled naive\n(observed)", "Weighted decomposition\n(approximate)",
            "Post-2011 harmonised\n(reference)", "Probabilistic scenario\n(MC, assumed priors)"),
  x = 1:4,
  OR = c(pooled$OR, mix_or, ref$OR, gp("OR_scenario_median")),
  lo = c(pooled$lo95, mix_or, ref$lo95, gp("OR_scenario_lo")),
  hi = c(pooled$hi95, mix_or, ref$hi95, gp("OR_scenario_hi")),
  type = c("observed", "mixture", "reference", "scenario"))
pc[, label := factor(label, levels = label)]
pbp <- ggplot(pc, aes(x = x, y = OR)) +
  geom_hline(yintercept = 1, colour = "grey60", linetype = "dashed", linewidth = 0.4) +
  geom_errorbar(aes(ymin = lo, ymax = hi), width = 0.22, colour = "grey30",
                linewidth = 0.5) +
  geom_point(aes(colour = type), size = 2.8) +
  scale_colour_manual(values = c(observed = OI[["grey"]], mixture = OI[["blue"]],
                                 reference = OI[["green"]], scenario = OI[["vermil"]])) +
  scale_x_continuous(breaks = 1:4, labels = levels(pc$label)) +
  labs(x = NULL, y = "Odds ratio (per doubling of SII)",
       title = "B  Estimates under different assumptions",
       caption = "Decomposition has no CI (approximation); MC bar is a 95% simulation interval, not a CI.") +
  coord_cartesian(ylim = c(0.85, 1.35)) +
  theme_pub() + theme(legend.position = "none",
                      plot.caption = element_text(size = 5.6))

fig7 <- plot_grid(pa, pbp, ncol = 1, rel_heights = c(1.15, 1), labels = NULL)
save_m(fig7, "Figure7_bias_correction", 180, 180)

cat("done\n")
