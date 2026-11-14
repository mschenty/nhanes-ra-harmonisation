# 发表级绘图统一主题与输出函数
# 规范：Okabe-Ito 色盲友好配色、300 dpi、矢量 PDF、无 Dingbats
suppressPackageStartupMessages({
  library(ggplot2)
  library(cowplot)
  library(scales)
})

BASE <- "D:/WorkBuddy/2026-11-04-16-41-34/RA_MR/publication"
FIG  <- file.path(BASE, "figures")
dir.create(FIG, showWarnings = FALSE, recursive = TRUE)

# Okabe-Ito 色盲友好色板
OI <- c(
  blue    = "#0072B2",
  orange  = "#E69F00",
  green   = "#009E73",
  vermil  = "#D55E00",
  purple  = "#CC79A7",
  sky     = "#56B4E9",
  yellow  = "#F0E442",
  black   = "#000000",
  grey    = "#7F7F7F"
)

# PTM 类型配色（≤6 类，色盲友好）
PTM_COL <- c(
  Citrullination = "#0072B2",
  Carbamylation  = "#D55E00",
  Lactylation    = "#009E73",
  Malonylation   = "#CC79A7",
  Acetylation    = "#E69F00",
  Succinylation  = "#56B4E9"
)

# 发表级主题（双栏宽度 ~180 mm，字号 8 pt）
theme_pub <- function(base_size = 8, base_family = "sans") {
  theme_bw(base_size = base_size, base_family = base_family) +
    theme(
      panel.grid.minor = element_blank(),
      panel.grid.major = element_line(colour = "#E8E8E8", linewidth = 0.2),
      panel.border = element_rect(colour = "black", linewidth = 0.35, fill = NA),
      panel.background = element_rect(fill = "white", colour = NA),
      plot.background = element_rect(fill = "white", colour = NA),
      axis.ticks = element_line(colour = "black", linewidth = 0.3),
      axis.text = element_text(colour = "black", size = base_size - 0.5),
      axis.title = element_text(colour = "black", size = base_size),
      legend.background = element_rect(fill = "white", colour = NA),
      legend.key = element_rect(fill = "white", colour = NA),
      legend.text = element_text(size = base_size - 0.5),
      legend.title = element_text(size = base_size),
      strip.background = element_rect(fill = "#F2F2F2", colour = "black", linewidth = 0.3),
      strip.text = element_text(size = base_size, face = "bold", colour = "black"),
      plot.title = element_text(size = base_size + 1, face = "bold", hjust = 0),
      plot.caption = element_text(size = base_size - 1, colour = "#404040", hjust = 0),
      plot.margin = margin(4, 4, 4, 4, "mm")
    )
}

# 输出 PDF（矢量）+ PNG 300dpi + TIFF 300dpi
save_pub <- function(p, stem, width = 180, height = 110, units = "mm", dpi = 300) {
  f_pdf <- file.path(FIG, paste0(stem, ".pdf"))
  f_png <- file.path(FIG, paste0(stem, ".png"))
  f_tif <- file.path(FIG, paste0(stem, ".tiff"))

  ggsave(f_pdf, plot = p, width = width, height = height, units = units,
         device = "pdf", useDingbats = FALSE)
  ggsave(f_png, plot = p, width = width, height = height, units = units,
         device = "png", dpi = dpi, bg = "white")
  ggsave(f_tif, plot = p, width = width, height = height, units = units,
         device = "tiff", dpi = dpi, compression = "lzw", bg = "white")
  cat(sprintf("  [OK] %s  (%.0f x %.0f mm, %d dpi)\n", stem, width, height, dpi))
}
