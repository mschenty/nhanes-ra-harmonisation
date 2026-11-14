# Sensitivity analysis for reviewer round 2, comment #1
# ---------------------------------------------------------------------------
# Issue: NHANES arthritis-type variables encode "Refused" = 7 and
#        "Don't know" = 9 as NUMERIC values, not system missing. The main
#        analysis defines a case as "judged RA by that particular rule" and
#        therefore retains 7/9 respondents as non-cases. The reviewer asks
#        for (a) the number of such respondents, (b) an explicit statement of
#        the handling rule, and (c) the corresponding estimates when they are
#        instead treated as outcome-missing and excluded.
#
# This script computes BOTH, using exactly the same survey design as
# paper_analysis.R (cycle-unique strata/PSU, WTMEC2YR/8, nest = TRUE).
# No number in the main text is changed by this script; it produces the
# supplementary sensitivity table only.
#
# Input : manuscript/paper_dataset.tsv
# Output: manuscript/results/sensitivity_unknown/*.tsv
suppressPackageStartupMessages({
  library(survey)
  library(data.table)
})
options(survey.lonely.psu = "adjust")

BASE <- "D:/WorkBuddy/2026-11-04-16-41-34/RA_MR/manuscript"
RES  <- file.path(BASE, "results", "sensitivity_unknown")
dir.create(RES, showWarnings = FALSE, recursive = TRUE)
w <- function(x, f) fwrite(x, file.path(RES, f), sep = "\t", na = "NA")
set.seed(20261111)

d <- fread(file.path(BASE, "paper_dataset.tsv"))

# Explicit, auditable flag. NA on ra_var_value means MCQ160A == 2 (no
# arthritis) or a genuinely missing type; neither is a 7/9 response.
d[, type_unknown := as.integer(!is.na(ra_var_value) & ra_var_value %in% c(7, 9))]
d[, type_valid_code := as.integer(!is.na(ra_var_value) & ra_var_value %in% c(1, 2, 3, 4))]

cat("=== Counts of 7/9 (arthritis-type unknown) ===\n")
count_one <- function(dat, label) {
  dat[, .(scope = label, n = .N,
          n_unknown7 = sum(ra_var_value == 7, na.rm = TRUE),
          n_unknown9 = sum(ra_var_value == 9, na.rm = TRUE),
          n_unknown_all = sum(type_unknown == 1),
          n_type_valid = sum(type_valid_code == 1))]
}
cnt <- rbind(
  count_one(d, "all records (8 cycles)"),
  count_one(d[adult_valid == 1], "adult_valid (>=20, main prevalence sample)"),
  count_one(d[adult_valid == 1 & has_all_indices == 1], "with all 4 indices"))
w(cnt, "00_unknown_counts_overall.tsv")
print(cnt, row.names = FALSE)

cnt2 <- d[adult_valid == 1,
          .(n = .N, n_unknown = sum(type_unknown == 1),
            pct_unknown = round(100 * mean(type_unknown == 1), 3)), by = era]
w(cnt2, "00_unknown_counts_by_era.tsv")
print(cnt2, row.names = FALSE)

## ------------------------------------------------------------ design helper
make_design <- function(dat, wt) {
  dat <- as.data.frame(dat)
  dat$strata_u <- interaction(dat$cycle, dat$strata, drop = TRUE)
  dat$psu_u   <- interaction(dat$cycle, dat$psu, drop = TRUE)
  for (v in c("sex", "race", "cycle", "era")) dat[[v]] <- factor(dat[[v]])
  dat$wt <- wt
  list(dat = dat,
       des = svydesign(id = ~psu_u, strata = ~strata_u, weights = ~wt,
                       nest = TRUE, data = dat))
}

DEFS <- c("RA_harmonized", "RA_naive_code2", "RA_naive_code1",
          "OA_harmonized", "arthritis_any")

## ------------------------------- prevalence, both handlings, both weights
prev_row <- function(dat, wtvar, rule_label, wt_label) {
  p <- copy(dat)
  p$wt_p <- p[[wtvar]] / 8
  D <- make_design(p, p$wt_p)
  rbindlist(lapply(DEFS, function(v) {
    est <- svyciprop(as.formula(paste0("~ I(", v, " == 1)")), D$des, method = "logit")
    data.table(rule = rule_label, weight = wt_label, definition = v,
               n = nrow(p),
               cases_unweighted = sum(p[[v]] == 1, na.rm = TRUE),
               prevalence_pct = as.numeric(est) * 100,
               lo95 = as.numeric(attr(est, "ci"))[1] * 100,
               hi95 = as.numeric(attr(est, "ci"))[2] * 100)
  }))
}

p_main <- d[adult_valid == 1]
p_excl <- d[adult_valid == 1 & type_unknown == 0]
prev <- rbindlist(list(
  prev_row(p_main, "wt_mec", "A_main_unknown_as_noncase", "MEC WTMEC2YR/8"),
  prev_row(p_excl, "wt_mec", "B_sens_unknown_excluded",  "MEC WTMEC2YR/8"),
  prev_row(p_main, "wt_int", "A_main_unknown_as_noncase", "interview WTINT2YR/8"),
  prev_row(p_excl, "wt_int", "B_sens_unknown_excluded",  "interview WTINT2YR/8")
))
prev[, delta_pp := NA_real_]
# delta computed against the corresponding main row
for (wl in unique(prev$weight)) for (dfn in unique(prev$definition)) {
  i0 <- which(prev$weight == wl & prev$definition == dfn &
              prev$rule == "A_main_unknown_as_noncase")
  i1 <- which(prev$weight == wl & prev$definition == dfn &
              prev$rule == "B_sens_unknown_excluded")
  if (length(i0) == 1 && length(i1) == 1)
    prev[i1, delta_pp := prevalence_pct - prev[i0, prevalence_pct]]
}
w(prev, "01_prevalence_by_unknown_rule.tsv")
cat("\n=== Weighted prevalence: main vs exclude-unknown (MEC weight) ===\n")
print(prev[weight == "MEC WTMEC2YR/8", .(rule, definition, n, cases_unweighted,
      prevalence_pct, lo95, hi95, delta_pp)], row.names = FALSE)

## ------------------------------------------- misclassification metrics
mis_row <- function(dat, wtvar, rule_label) {
  p <- copy(dat)
  p$wt_p <- p[[wtvar]] / 8
  D <- make_design(p, p$wt_p)
  rbindlist(lapply(c("ALL", "2003-2010 (pre-flip)", "2011-2018 (post-flip)"), function(er) {
    sub <- if (er == "ALL") D$des else subset(D$des, era == er)
    t <- svytable(~ RA_naive_code2 + RA_harmonized, sub)
    tp <- t["1", "1"]; fp <- t["1", "0"]
    fn <- t["0", "1"]; tn <- t["0", "0"]
    po <- (tp + tn) / sum(t)
    pe <- ((tp + fp) * (tp + fn) + (fn + tn) * (fp + tn)) / sum(t)^2
    data.table(rule = rule_label, era = er,
               n_unweighted = if (er == "ALL") nrow(p) else nrow(p[p$era == er]),
               sensitivity = tp / (tp + fn), specificity = tn / (tn + fp),
               PPV = tp / (tp + fp), NPV = tn / (tn + fn),
               kappa = (po - pe) / (1 - pe))
  }))
}
mis <- rbindlist(list(
  mis_row(p_main, "wt_mec", "A_main_unknown_as_noncase"),
  mis_row(p_excl, "wt_mec", "B_sens_unknown_excluded")
))
w(mis, "02_misclassification_by_unknown_rule.tsv")
cat("\n=== Misclassification: main vs exclude-unknown ===\n")
print(mis, row.names = FALSE)

## ------------------------------------------------- regression, both handlings
covs <- c("age", "sex", "race", "bmi", "pir", "wt_mec", "psu", "strata")
idx  <- c("log2_SII", "log2_NLR", "log2_PLR", "log2_PIV")
build_a <- function(dat) {
  a <- dat[adult_valid == 1 & has_all_indices == 1]
  for (v in c(covs, idx)) a[[v]] <- as.numeric(a[[v]])
  a <- a[complete.cases(a[, c(covs, idx), with = FALSE]), ]
  a$wt_n <- a$wt_mec / uniqueN(a$cycle)
  a
}
fit_or <- function(outcome, exposure, design) {
  f <- as.formula(paste(outcome, "~", exposure,
                        "+ age + sex + race + bmi + pir + cycle"))
  m <- try(svyglm(f, family = quasibinomial(), design = design), silent = TRUE)
  if (inherits(m, "try-error")) return(NULL)
  s <- summary(m)$coefficients[exposure, ]
  data.table(outcome = outcome, exposure = exposure,
             OR = exp(s["Estimate"]),
             lo95 = exp(s["Estimate"] - 1.96 * s["Std. Error"]),
             hi95 = exp(s["Estimate"] + 1.96 * s["Std. Error"]),
             p = s[["Pr(>|t|)"]])
}

run_or <- function(dat, rule_label) {
  a <- build_a(dat)
  D <- make_design(a, a$wt_n)
  aa <- as.data.table(D$dat)
  main <- rbindlist(lapply(c("RA_harmonized", "RA_naive_code2", "RA_naive_code1"), function(o)
    rbindlist(lapply(idx, function(e) fit_or(o, e, D$des)))))
  main[, `:=`(rule = rule_label, n = nrow(a),
              n_unknown = sum(a$type_unknown == 1))]
  era <- rbindlist(lapply(levels(aa$era), function(er) {
    sub <- subset(D$des, era == er)
    rbindlist(lapply(c("RA_harmonized", "RA_naive_code2"), function(o) {
      r <- fit_or(o, "log2_SII", sub); if (is.null(r)) return(NULL)
      r[, era := er]
    }))
  }))
  era[, `:=`(rule = rule_label, n = NA_integer_)]
  list(main = main, era = era, n = nrow(a), n_unknown = sum(a$type_unknown == 1))
}

r_main <- run_or(d,                          "A_main_unknown_as_noncase")
r_excl <- run_or(d[type_unknown == 0],      "B_sens_unknown_excluded")
w(rbindlist(list(r_main$main, r_excl$main), fill = TRUE),
  "03_main_or_by_unknown_rule.tsv")
w(rbindlist(list(r_main$era,  r_excl$era),  fill = TRUE),
  "04_era_or_by_unknown_rule.tsv")
cat("\n=== Analytic sample sizes ===\n")
cat(sprintf("main  n=%d (7/9 retained as non-cases: %d)\n", r_main$n, r_main$n_unknown))
cat(sprintf("sens  n=%d (7/9 excluded: 0)\n", r_excl$n))
cat("\n=== log2(SII) OR: main vs exclude-unknown ===\n")
print(rbindlist(list(r_main$main, r_excl$main))[
  exposure == "log2_SII", .(rule, outcome, n, OR, lo95, hi95, p)], row.names = FALSE)
cat("\n=== Era-stratified log2(SII) OR ===\n")
print(rbindlist(list(r_main$era, r_excl$era))[
  , .(rule, era, outcome, OR, lo95, hi95, p)], row.names = FALSE)

## --------------------------------------------------------------- summary
sm <- data.table(
  item = c("prevalence_sample_main_n", "prevalence_sample_excl_n",
           "unknown_7_9_in_prevalence_sample",
           "unknown_pct_in_prevalence_sample",
           "analytic_sample_main_n", "analytic_sample_excl_n",
           "unknown_in_analytic_sample",
           "OR_harmonised_main", "OR_harmonised_excl",
           "OR_naive_code2_main", "OR_naive_code2_excl"),
  value = c(nrow(p_main), nrow(p_excl), sum(p_main$type_unknown == 1),
            100 * mean(p_main$type_unknown == 1),
            r_main$n, r_excl$n, r_main$n_unknown,
            r_main$main[outcome == "RA_harmonized" & exposure == "log2_SII", OR],
            r_excl$main[outcome == "RA_harmonized" & exposure == "log2_SII", OR],
            r_main$main[outcome == "RA_naive_code2" & exposure == "log2_SII", OR],
            r_excl$main[outcome == "RA_naive_code2" & exposure == "log2_SII", OR]))
w(sm, "05_summary.tsv")
cat("\n=== Summary ===\n"); print(sm, row.names = FALSE)
cat("\nDONE sensitivity_unknown_type.R\n")
