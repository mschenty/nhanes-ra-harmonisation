# -*- coding: utf-8 -*-
# NHANES RA 定义错分对「RA × 炎症指数」效应量的影响（survey-weighted pilot）
# 依赖：survey 包（2026-11-07 已安装）
# 目的：给出「harmonized 定义 vs 跨周期单一数值规则」在同一模型下的 OR 差异。
suppressPackageStartupMessages(library(survey))
options(survey.lonely.psu = "adjust")

BASE <- "D:/WorkBuddy/2026-11-04-16-41-34/RA_MR/clinical_db_screen"
d <- read.delim(file.path(BASE, "nhanes_ra_harmonized.tsv"),
                sep = "\t", stringsAsFactors = FALSE, check.names = FALSE)

cat("raw rows:", nrow(d), "\n")
d <- d[d$adult20 == 1 & d$valid_ra_info == 1, ]
d <- d[is.finite(d$SII) & d$SII > 0 & is.finite(d$log2_SII), ]
d <- d[is.finite(d$age) & is.finite(d$sex) & is.finite(d$race) &
         is.finite(d$bmi) & is.finite(d$pir) & is.finite(d$wt_mec) &
         is.finite(d$psu) & is.finite(d$strata), ]
# SII 来自 CBC，仅 D-J 共 7 个 cycle 可用 -> 权重除以 7
n_cyc <- length(unique(d$cycle))
d$wt7 <- d$wt_mec / n_cyc
d$strata_u <- interaction(d$cycle, d$strata, drop = TRUE)
d$psu_u <- interaction(d$cycle, d$psu, drop = TRUE)
d$sex <- factor(d$sex)
d$race <- factor(d$race)
d$cycle <- factor(d$cycle)
d$era <- factor(d$era)
br <- unique(as.numeric(quantile(d$SII, c(0, .25, .5, .75, 1), na.rm = TRUE)))
d$SII_q <- factor(as.integer(cut(d$SII, breaks = br,
                                  include.lowest = TRUE, labels = FALSE)))
cat("analytic rows:", nrow(d), "| cycles:", n_cyc,
    "| harmonized RA:", sum(d$RA_harmonized),
    "| naive code2 RA:", sum(d$RA_naive_code2),
    "| naive code1 RA:", sum(d$RA_naive_code1), "\n")

des <- svydesign(id = ~psu_u, strata = ~strata_u, weights = ~wt7,
                 nest = TRUE, data = d)

fit <- function(outcome, dat = d, design = NULL) {
  f <- as.formula(paste(outcome, "~ log2_SII + age + sex + race + bmi + pir + cycle"))
  dd <- if (is.null(design)) {
    svydesign(id = ~psu_u, strata = ~strata_u, weights = ~wt7,
              nest = TRUE, data = dat)
  } else design
  m <- try(svyglm(f, family = quasibinomial(), design = dd), silent = TRUE)
  if (inherits(m, "try-error")) return(NULL)
  s <- summary(m)$coefficients["log2_SII", ]
  data.frame(outcome = outcome,
             OR_per_log2SII = exp(s["Estimate"]),
             lo95 = exp(s["Estimate"] - 1.96 * s["Std. Error"]),
             hi95 = exp(s["Estimate"] + 1.96 * s["Std. Error"]),
             p = s[["Pr(>|t|)"]], n = nrow(dat),
             stringsAsFactors = FALSE)
}

rows <- list()
for (oc in c("RA_harmonized", "RA_naive_code2", "RA_naive_code1",
             "OA_harmonized")) {
  rows[[length(rows) + 1]] <- fit(oc)
  rows[[length(rows)]]$scope <- "ALL 2005-2018"
}
# 分 era：错分只应发生在 pre-flip
for (er in levels(d$era)) {
  sub <- d[d$era == er, ]
  for (oc in c("RA_harmonized", "RA_naive_code2", "RA_naive_code1")) {
    r <- fit(oc, dat = sub)
    if (!is.null(r)) {
      r$scope <- paste0("era=", er, " (n=", nrow(sub), ")")
      rows[[length(rows) + 1]] <- r
    }
  }
}
res <- do.call(rbind, rows)
res <- res[, c("scope", "outcome", "n", "OR_per_log2SII", "lo95", "hi95", "p")]
res[, 4:7] <- lapply(res[, 4:7], function(x) signif(as.numeric(x), 4))
write.table(res, file.path(BASE, "ra_definition_impact_OR.tsv"),
            sep = "\t", row.names = FALSE, quote = FALSE)
print(res, row.names = FALSE)

# 附加：Q4 vs Q1（复刻常见发表格式）
fit_q <- function(outcome) {
  f <- as.formula(paste(outcome, "~ SII_q + age + sex + race + bmi + pir + cycle"))
  m <- svyglm(f, family = quasibinomial(), design = des)
  s <- summary(m)$coefficients
  k <- grep("^SII_q", rownames(s))
  data.frame(outcome = outcome, term = rownames(s)[k],
             OR = exp(s[k, "Estimate"]),
             lo95 = exp(s[k, "Estimate"] - 1.96 * s[k, "Std. Error"]),
             hi95 = exp(s[k, "Estimate"] + 1.96 * s[k, "Std. Error"]),
             p = s[k, "Pr(>|t|)"], stringsAsFactors = FALSE)
}
qres <- do.call(rbind, lapply(c("RA_harmonized", "RA_naive_code2",
                                "RA_naive_code1"), fit_q))
qres[, 3:6] <- lapply(qres[, 3:6], function(x) signif(as.numeric(x), 4))
write.table(qres, file.path(BASE, "ra_definition_impact_OR_quartile.tsv"),
            sep = "\t", row.names = FALSE, quote = FALSE)
cat("\n--- Q4 vs Q1 ---\n")
print(qres, row.names = FALSE)
cat("\nDONE\n")
