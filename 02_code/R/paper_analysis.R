# Paper: NHANES self-reported RA definition harmonisation
# All survey-weighted estimates and regression models for the manuscript.
# Input : manuscript/paper_dataset.tsv
# Output: manuscript/results/*.tsv  (every number quoted in the paper)
#
# v2 revision (responding to external methodological review):
#  * All EIGHT cycles now contribute CBC data (2003-2004 = L25_C.XPT, which
#    uses identical variables/method to CBC_D..CBC_J). The regression weight
#    divisor is derived from the number of cycles actually present (8), not
#    hard-coded as 7.
#  * Prevalence and misclassification (questionnaire-only outcomes) are
#    estimated with the MEC weight WTMEC2YR/8 as PRIMARY. The target
#    population is adults aged >=20 years who COMPLETED THE MEC EXAMINATION.
#    The interview weight WTINT2YR/8 is recomputed in full as a SENSITIVITY
#    analysis; its target population (interview-completing adults) is NOT the
#    same as the primary target population. Regression models include CBC (an
#    examination component) and therefore use WTMEC2YR/n_cycles.
#  * Weight choice is documented separately for prevalence and regression,
#    and matches manuscript sections 2.5, 3.2 and 4.5 exactly.
#    (An earlier draft of this header said the interview weight was primary;
#     that was never the behaviour of the code below and has been corrected.)
suppressPackageStartupMessages({
  library(survey)
  library(splines)
  library(data.table)
})
options(survey.lonely.psu = "adjust")

BASE <- "D:/WorkBuddy/2026-11-04-16-41-34/RA_MR/manuscript"
RES  <- file.path(BASE, "results")
dir.create(RES, showWarnings = FALSE, recursive = TRUE)
w <- function(x, f) fwrite(x, file.path(RES, f), sep = "\t", na = "NA")

d <- fread(file.path(BASE, "paper_dataset.tsv"))
cat("records:", nrow(d), "\n")

## ---------------------------------------------------------------- sample flow
d$adult_valid <- as.integer(d$adult_valid)
d$has_all_indices <- as.integer(d$has_all_indices)
flow <- data.table(
  step = c("All NHANES 2003-2018 records (8 cycles)",
           "Age >= 20 y with valid arthritis information",
           "With complete CBC-derived inflammatory indices (8 cycles)",
           "With complete covariates and MEC weights (analytic sample)"),
  n = c(nrow(d),
        sum(d$adult_valid == 1, na.rm = TRUE),
        sum(d$adult_valid == 1 & d$has_all_indices == 1, na.rm = TRUE),
        NA_integer_)
)

## ---------------------------------------------------------- helper: design
make_design <- function(dat, wt) {
  dat <- as.data.frame(dat)
  dat$strata_u <- interaction(dat$cycle, dat$strata, drop = TRUE)
  dat$psu_u   <- interaction(dat$cycle, dat$psu, drop = TRUE)
  for (v in c("sex", "race", "cycle", "era", "type_pair")) dat[[v]] <- factor(dat[[v]])
  dat$wt <- wt
  list(dat = dat,
       des = svydesign(id = ~psu_u, strata = ~strata_u, weights = ~wt,
                       nest = TRUE, data = dat))
}

DEFS <- c("RA_harmonized", "RA_naive_code2", "RA_naive_code1",
          "OA_harmonized", "arthritis_any")
ERAS <- c("ALL", "2003-2010 (pre-flip)", "2011-2018 (post-flip)")

## ------------- 1. weighted prevalence, two weight choices (8 cycles each)
p8 <- d[adult_valid == 1]

prevalence_by_weight <- function(wtvar, label) {
  p <- copy(p8)
  p$wt_p <- p[[wtvar]] / 8
  D <- make_design(p, p$wt_p)
  rbindlist(lapply(DEFS, function(v) {
    rbindlist(lapply(ERAS, function(er) {
      sub <- if (er == "ALL") D$des else subset(D$des, era == er)
      f <- as.formula(paste0("~ I(", v, " == 1)"))
      est <- svyciprop(f, sub, method = "logit")
      data.table(weight = label, definition = v, era = er,
                 n = if (er == "ALL") nrow(p) else nrow(p[p$era == er]),
                 cases_unweighted = if (er == "ALL") sum(p[[v]] == 1, na.rm = TRUE)
                   else sum(p[[v]][p$era == er] == 1, na.rm = TRUE),
                 prevalence_pct = as.numeric(est) * 100,
                 lo95 = as.numeric(attr(est, "ci"))[1] * 100,
                 hi95 = as.numeric(attr(est, "ci"))[2] * 100)
    }))
  }))
}

prev_mec <- prevalence_by_weight("wt_mec", "MEC WTMEC2YR/8 (primary)")
prev_int <- prevalence_by_weight("wt_int", "interview WTINT2YR/8 (sensitivity)")
prev <- rbindlist(list(prev_mec, prev_int))
w(prev, "01_weighted_prevalence.tsv")
w(prev_int, "01b_weighted_prevalence_interview.tsv")

## ------------- 2. weighted misclassification metrics (both weight choices)
misclass_by_weight <- function(wtvar, label) {
  p <- copy(p8)
  p$wt_p <- p[[wtvar]] / 8
  D <- make_design(p, p$wt_p)
  rbindlist(lapply(ERAS, function(er) {
    sub <- if (er == "ALL") D$des else subset(D$des, era == er)
    t <- svytable(~ RA_naive_code2 + RA_harmonized, sub)
    tp <- t["1", "1"]; fp <- t["1", "0"]
    fn <- t["0", "1"]; tn <- t["0", "0"]
    po <- (tp + tn) / sum(t)
    pe <- ((tp + fp) * (tp + fn) + (fn + tn) * (fp + tn)) / sum(t)^2
    data.table(weight = label, era = er, TP_w = tp, FP_w = fp, FN_w = fn, TN_w = tn,
               sensitivity = tp / (tp + fn), specificity = tn / (tn + fp),
               PPV = tp / (tp + fp), NPV = tn / (tn + fn),
               kappa = (po - pe) / (1 - pe))
  }))
}
mis_w <- rbindlist(list(misclass_by_weight("wt_mec", "MEC (primary)"),
                        misclass_by_weight("wt_int", "interview (sensitivity)")))
w(mis_w, "02_misclassification_weighted.tsv")

## ------------------------------------------------------- 3. analytic sample
covs <- c("age", "sex", "race", "bmi", "pir", "wt_mec", "psu", "strata")
idx  <- c("log2_SII", "log2_NLR", "log2_PLR", "log2_PIV")
a <- d[adult_valid == 1 & has_all_indices == 1]
for (v in c(covs, idx)) a[[v]] <- as.numeric(a[[v]])
a <- a[complete.cases(a[, c(covs, idx), with = FALSE]), ]
n_cyc <- uniqueN(a$cycle)
a$wt_n <- a$wt_mec / n_cyc
flow$n[4] <- nrow(a)
w(flow, "00_sample_flow.tsv")
cat("analytic n:", nrow(a), "| cycles:", n_cyc, "\n")

for (k in c("SII", "NLR", "PLR", "PIV")) {
  br <- unique(as.numeric(quantile(a[[k]], c(0, .25, .5, .75, 1), na.rm = TRUE)))
  a[[paste0(k, "_q")]] <- factor(as.integer(cut(a[[k]], breaks = br,
                               include.lowest = TRUE, labels = FALSE)))
}
Da  <- make_design(a, a$wt_n)
des <- Da$des
aa  <- as.data.table(Da$dat)

## ------------------------------------------------------- 4. main OR per log2
fit_or <- function(outcome, exposure, dat, design, extra = NULL) {
  f <- as.formula(paste(outcome, "~", exposure,
                        "+ age + sex + race + bmi + pir + cycle",
                        if (!is.null(extra)) paste0(" + ", extra) else ""))
  m <- try(svyglm(f, family = quasibinomial(), design = design), silent = TRUE)
  if (inherits(m, "try-error")) return(NULL)
  s <- summary(m)$coefficients[exposure, ]
  data.table(outcome = outcome, exposure = exposure,
             OR = exp(s["Estimate"]),
             lo95 = exp(s["Estimate"] - 1.96 * s["Std. Error"]),
             hi95 = exp(s["Estimate"] + 1.96 * s["Std. Error"]),
             p = s[["Pr(>|t|)"]], n = nrow(dat))
}
outs <- c("RA_harmonized", "RA_naive_code2", "RA_naive_code1")
main <- rbindlist(lapply(outs, function(o)
  rbindlist(lapply(idx, function(e) fit_or(o, e, aa, des)))))
main$scope <- paste0("all ", n_cyc, " cycles")
w(main, "03_main_or_per_log2.tsv")

## ------------------------------------------------------ 5. quartile Q4 vs Q1
fit_q <- function(outcome, qv, design) {
  f <- as.formula(paste(outcome, "~", qv,
                        "+ age + sex + race + bmi + pir + cycle"))
  m <- svyglm(f, family = quasibinomial(), design = design)
  s <- summary(m)$coefficients
  k <- grep(paste0("^", qv), rownames(s))
  data.table(outcome = outcome, exposure = qv, term = rownames(s)[k],
             OR = exp(s[k, "Estimate"]),
             lo95 = exp(s[k, "Estimate"] - 1.96 * s[k, "Std. Error"]),
             hi95 = exp(s[k, "Estimate"] + 1.96 * s[k, "Std. Error"]),
             p = s[k, "Pr(>|t|)"])
}
quart <- rbindlist(lapply(outs, function(o)
  rbindlist(lapply(paste0(c("SII", "NLR", "PLR", "PIV"), "_q"),
                   function(q) fit_q(o, q, des)))))
w(quart, "04_quartile_or.tsv")

## ------------------------------------------------------- 6. era-stratified
era_rows <- list()
for (er in levels(aa$era)) {
  sub <- subset(des, era == er)
  for (o in outs) {
    r <- fit_or(o, "log2_SII", aa, sub)
    if (!is.null(r)) {
      r$n <- nrow(aa[aa$era == er])
      r$era <- er
      era_rows[[length(era_rows) + 1]] <- r
    }
  }
}
w(rbindlist(era_rows), "05_era_stratified_or.tsv")

## ------------------------------------------------------- 7. RCS (ns, df = 3)
rcs_curve <- function(outcome, index, knots_df = 3, ngrid = 60) {
  x <- aa[[paste0("log2_", index)]]
  nsb <- ns(x, df = knots_df)
  kn <- attr(nsb, "knots"); bk <- attr(nsb, "Boundary.knots")
  for (j in 1:knots_df) aa[[paste0("ns", index, "_", j)]] <- nsb[, j]
  dd <- make_design(aa, aa$wt_n)$des
  f <- as.formula(paste(outcome, "~", paste0("ns", index, "_", 1:knots_df,
                                             collapse = " + "),
                        "+ age + sex + race + bmi + pir + cycle"))
  m <- svyglm(f, family = quasibinomial(), design = dd)
  ref <- median(x, na.rm = TRUE)
  gx <- seq(quantile(x, .05, na.rm = TRUE), quantile(x, .95, na.rm = TRUE),
            length.out = ngrid)
  nd <- as.data.frame(aa)[rep(1, ngrid), , drop = FALSE]
  nd$age <- median(aa$age, na.rm = TRUE)
  nd$bmi <- median(aa$bmi, na.rm = TRUE)
  nd$pir <- median(aa$pir, na.rm = TRUE)
  nd$sex <- factor(levels(aa$sex)[1], levels = levels(aa$sex))
  nd$race <- factor(levels(aa$race)[1], levels = levels(aa$race))
  nd$cycle <- factor(levels(aa$cycle)[1], levels = levels(aa$cycle))
  nsg <- ns(gx, knots = kn, Boundary.knots = bk)
  for (j in 1:knots_df) nd[[paste0("ns", index, "_", j)]] <- nsg[, j]
  Xp <- model.matrix(delete.response(terms(m)), nd, xlev = m$xlevels)
  b <- coef(m); V <- vcov(m)
  b2 <- b[colnames(Xp)]
  lp <- as.vector(Xp %*% b2)
  V2 <- V[colnames(Xp), colnames(Xp), drop = FALSE]
  se <- sqrt(rowSums((Xp %*% V2) * Xp))
  ref_lp <- as.vector(Xp[which.min(abs(gx - ref)), , drop = FALSE] %*% b2)
  data.table(outcome = outcome, index = index, log2_value = gx,
             raw_value = 2^gx, ref_log2 = ref, ref_raw = 2^ref,
             OR = exp(lp - ref_lp),
             lo95 = exp(lp - 1.96 * se - ref_lp),
             hi95 = exp(lp + 1.96 * se - ref_lp))
}
rcs <- rbindlist(lapply(c("SII", "PIV"), function(k)
  rbindlist(lapply(c("RA_harmonized", "RA_naive_code2"),
                   function(o) rcs_curve(o, k)))))
w(rcs, "06_rcs_curves.tsv")

# Design-based Wald test: joint test of the two NON-LINEAR spline basis terms
# (terms 2 and 3) added over a model linear in log2(index), df = 2.
nl <- list()
for (k in c("SII", "PIV")) {
  z <- copy(aa)
  nsb <- ns(z[[paste0("log2_", k)]], df = 3)
  for (j in 1:3) z[[paste0("ns", k, "_", j)]] <- nsb[, j]
  dz <- make_design(z, z$wt_n)$des
  for (o in c("RA_harmonized", "RA_naive_code2")) {
    f <- as.formula(paste(o, "~", paste0("ns", k, "_", 1:3, collapse = " + "),
                          "+ age + sex + race + bmi + pir + cycle"))
    m <- svyglm(f, family = quasibinomial(), design = dz)
    tn <- paste0("ns", k, "_", c(2, 3))
    b <- coef(m)[tn]; V <- vcov(m)[tn, tn, drop = FALSE]
    W <- as.numeric(t(b) %*% solve(V) %*% b)
    nl[[length(nl) + 1]] <- data.table(index = k, outcome = o,
      wald_chi2 = W, df = 2, p = pchisq(W, df = 2, lower.tail = FALSE))
  }
}
w(rbindlist(nl), "06b_rcs_nonlinearity.tsv")

## -------------------------------------------------- 8. sensitivity analyses
sens <- list()
add <- function(tag, dt) { dt$analysis <- tag; sens <<- c(sens, list(dt)); invisible(NULL) }

# (a) unweighted logistic regression
for (o in outs) for (e in c("log2_SII", "log2_PIV")) {
  f <- as.formula(paste(o, "~", e, "+ age + sex + race + bmi + pir + cycle"))
  m <- glm(f, family = binomial(), data = aa)
  s <- summary(m)$coefficients[e, ]
  add("unweighted logistic", data.table(outcome = o, exposure = e,
      OR = exp(s["Estimate"]), lo95 = exp(s["Estimate"] - 1.96 * s["Std. Error"]),
      hi95 = exp(s["Estimate"] + 1.96 * s["Std. Error"]),
      p = s[["Pr(>|z|)"]], n = nrow(aa)))
}
# (b) interview weight instead of MEC weight (regression sensitivity only)
b <- aa; b$wt_alt <- b$wt_int / n_cyc
db <- make_design(b, b$wt_alt)$des
for (o in c("RA_harmonized", "RA_naive_code2")) {
  r <- fit_or(o, "log2_SII", b, db); if (!is.null(r)) add("interview weight", r)
}
# (c) additional biochemical covariates
for (o in c("RA_harmonized", "RA_naive_code2")) {
  r <- fit_or(o, "log2_SII", aa, des, extra = "LBXSAL + LBXSCR")
  if (!is.null(r)) add("+ albumin + creatinine", r)
}
# (d) minimal adjustment (age, sex, race only) on a larger available-case sample
am <- d[adult_valid == 1 & has_all_indices == 1]
for (v in c("age", "sex", "race", "log2_SII", "wt_mec", "psu", "strata"))
  am[[v]] <- as.numeric(am[[v]])
am <- am[complete.cases(am[, c("age", "sex", "race", "log2_SII",
                               "wt_mec", "psu", "strata"), with = FALSE]), ]
am$wt_n <- am$wt_mec / n_cyc
dm <- make_design(am, am$wt_n)$des
for (o in c("RA_harmonized", "RA_naive_code2")) {
  f <- as.formula(paste(o, "~ log2_SII + age + sex + race"))
  m <- svyglm(f, family = quasibinomial(), design = dm)
  s <- summary(m)$coefficients["log2_SII", ]
  add("minimal adjustment, larger n", data.table(outcome = o,
      exposure = "log2_SII", OR = exp(s["Estimate"]),
      lo95 = exp(s["Estimate"] - 1.96 * s["Std. Error"]),
      hi95 = exp(s["Estimate"] + 1.96 * s["Std. Error"]),
      p = s[["Pr(>|t|)"]], n = nrow(am)))
}
# (e) RA vs OA restricted cohort (mutually exclusive self-reported types)
ar <- aa[aa$in_ra_oa == 1, ]
dr <- make_design(ar, ar$wt_n)$des
for (o in c("RA_harmonized", "RA_naive_code2")) {
  r <- fit_or(o, "log2_SII", ar, dr); if (!is.null(r)) add("RA vs OA only", r)
}
# (f) era subsets
for (er in levels(aa$era)) {
  sub <- subset(des, era == er)
  for (o in c("RA_harmonized", "RA_naive_code2")) {
    r <- fit_or(o, "log2_SII", aa, sub)
    if (!is.null(r)) {
      r$n <- nrow(aa[aa$era == er])
      add(paste0("subset: ", er), r)
    }
  }
}
sens_dt <- rbindlist(sens, fill = TRUE)
w(sens_dt, "07_sensitivity.tsv")

## ------------------------------------------- 9. covariate/era description
desc <- aa[, .(n = .N,
               age_mean = mean(age, na.rm = TRUE),
               age_sd = sd(age, na.rm = TRUE),
               female_pct = 100 * mean(as.numeric(as.character(sex)) == 2, na.rm = TRUE),
               bmi_mean = mean(bmi, na.rm = TRUE),
               n_RA_harmonized = sum(RA_harmonized),
               n_RA_naive2 = sum(RA_naive_code2)), by = era]
w(desc, "08_analytic_sample_description.tsv")

cat("\n--- main OR ---\n"); print(main, row.names = FALSE)
cat("\n--- weighted prevalence (ALL, MEC primary) ---\n")
print(prev_mec[era == "ALL"], row.names = FALSE)
cat("\n--- weighted prevalence (ALL, interview sensitivity) ---\n")
print(prev_int[era == "ALL"], row.names = FALSE)
cat("\n--- flow ---\n"); print(flow, row.names = FALSE)
cat("\nDONE\n")
