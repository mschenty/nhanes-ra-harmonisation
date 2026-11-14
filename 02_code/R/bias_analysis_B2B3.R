# B2 + B3: disease-substitution EXPLORATORY decomposition and scenario analysis
# ---------------------------------------------------------------------------
# v2 revision (responding to external methodological review):
#
#  * A pooled logistic OR is NOT an algebraic weighted average of stratum-
#    specific ORs. Odds ratios are non-collapsible; the pooled estimate also
#    depends on the shared control group, survey weights and covariate
#    adjustment. Accordingly the weighted combination below is reported ONLY
#    as an exploratory numerical decomposition / schematic sensitivity
#    display. It is not an "identity" and is not used to prove that the
#    attenuation is caused by disease substitution.
#  * w denotes the share of SUBSTITUTED (OA) cases among captured "cases".
#    v1 mislabelled the value 0.615 as f = share of true RA among cases.
#  * The post-2011 harmonised estimate is a REFERENCE ESTIMATE FREE OF THE
#    CODING ARTEFACT. It is neither a "true effect" nor a "deterministic
#    anchor": harmonisation fixes code-to-category mapping, not clinical
#    diagnosis.
#  * The probabilistic bias analysis is an ILLUSTRATIVE SCENARIO built on
#    assumed sensitivity/specificity distributions. These are not pooled
#    literature estimates. It applies a simplified non-differential
#    misclassification correction to a point estimate; it does not refit the
#    survey model and does not model differential error by cycle.
#
# Input : manuscript/paper_dataset.tsv  (all 8 cycles, incl. L25_C.XPT)
# Output: manuscript/results/bias/*.tsv
suppressPackageStartupMessages({
  library(survey)
  library(data.table)
})

BASE <- "D:/WorkBuddy/2026-11-04-16-41-34/RA_MR/manuscript"
RES  <- file.path(BASE, "results", "bias")
dir.create(RES, showWarnings = FALSE, recursive = TRUE)
w <- function(x, f) fwrite(x, file.path(RES, f), sep = "\t", na = "NA")
set.seed(20261108)

d <- fread(file.path(BASE, "paper_dataset.tsv"))
cat("records:", nrow(d), "\n")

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
options(survey.lonely.psu = "adjust")

## ------------------------------------------------------------- analytic sample
covs <- c("age", "sex", "race", "bmi", "pir", "wt_mec", "psu", "strata")
a <- d[adult_valid == 1 & has_all_indices == 1]
for (v in c(covs, "log2_SII")) a[[v]] <- as.numeric(a[[v]])
a <- a[complete.cases(a[, c(covs, "log2_SII"), with = FALSE]), ]
n_cyc <- uniqueN(a$cycle)
a$wt_n <- a$wt_mec / n_cyc
Da <- make_design(a, a$wt_n)
des <- Da$des
aa  <- as.data.table(Da$dat)
cat("analytic n:", nrow(a), "| cycles:", n_cyc, "\n")

fit_or <- function(outcome, design, dat) {
  f <- as.formula(paste(outcome, "~ log2_SII + age + sex + race + bmi + pir + cycle"))
  m <- try(svyglm(f, family = quasibinomial(), design = design), silent = TRUE)
  if (inherits(m, "try-error")) return(NULL)
  s <- summary(m)$coefficients["log2_SII", ]
  data.table(outcome = outcome,
             OR = exp(s["Estimate"]),
             lo95 = exp(s["Estimate"] - 1.96 * s["Std. Error"]),
             hi95 = exp(s["Estimate"] + 1.96 * s["Std. Error"]),
             p = s[["Pr(>|t|)"]], n = nrow(dat))
}

## ----------------------------------------------------- B2 : stratified ORs
pre  <- subset(des, era == "2003-2010 (pre-flip)")
post <- subset(des, era == "2011-2018 (post-flip)")

# pre-flip naive ==2 selects the SUBSTITUTED disease (OA); post-flip ==2
# selects harmonised RA. These are stratum-specific estimates, each against
# the same pooled comparison group -- they are NOT components of an exact
# algebraic decomposition of the pooled OR.
or_oa_pre  <- fit_or("RA_naive_code2", pre,  aa[era == "2003-2010 (pre-flip)"])
or_ra_post <- fit_or("RA_naive_code2", post, aa[era == "2011-2018 (post-flip)"])
or_ra_harm_pre  <- fit_or("RA_harmonized", pre,  aa[era == "2003-2010 (pre-flip)"])
or_ra_harm_post <- fit_or("RA_harmonized", post, aa[era == "2011-2018 (post-flip)"])
or_naive_pooled <- fit_or("RA_naive_code2", des, aa)
or_harm_pooled  <- fit_or("RA_harmonized", des, aa)

or_oa_pre[,  group := "OR_OA (pre-flip naive code2, substituted disease)"]
or_ra_post[, group := "OR_RA (post-flip naive code2)"]
or_ra_harm_pre[,  group := "harmonised RA (pre-flip)"]
or_ra_harm_post[, group := "harmonised RA (post-flip, coding-artefact-free reference)"]
or_naive_pooled[, group := "pooled naive code2"]
or_harm_pooled[,  group := "pooled harmonised"]

strat <- rbindlist(list(or_oa_pre, or_ra_post, or_ra_harm_pre, or_ra_harm_post,
                        or_naive_pooled, or_harm_pooled), fill = TRUE)
w(strat, "B2_stratified_OR.tsv")
cat("\n--- B2 stratified OR ---\n"); print(strat[, .(group, OR, lo95, hi95, p, n)], row.names = FALSE)

## ------------- B2 : exploratory numerical decomposition (NOT an identity)
# Weighted average on the log-OR scale, weights = share of pooled naive cases
# contributed by each era. Because ORs are non-collapsible this is an
# approximation only; we report the discrepancy explicitly.
cases_pre  <- sum(aa$RA_naive_code2[aa$era == "2003-2010 (pre-flip)"] == 1)
cases_post <- sum(aa$RA_naive_code2[aa$era == "2011-2018 (post-flip)"] == 1)
w_pre  <- cases_pre  / (cases_pre + cases_post)   # substituted (OA) share
w_post <- cases_post / (cases_pre + cases_post)
log_oa  <- log(or_oa_pre$OR)
log_ra  <- log(or_ra_post$OR)
mix_log <- w_pre * log_oa + w_post * log_ra

wt_pre  <- sum(aa$wt_n[aa$era == "2003-2010 (pre-flip)" & aa$RA_naive_code2 == 1])
wt_post <- sum(aa$wt_n[aa$era == "2011-2018 (post-flip)" & aa$RA_naive_code2 == 1])
ww_pre  <- wt_pre / (wt_pre + wt_post)
ww_post <- wt_post / (wt_pre + wt_post)
mix_log_w <- ww_pre * log_oa + ww_post * log_ra

mixture <- data.table(
  quantity = c("cases_pre_substituted", "cases_post_target",
               "case_share_substituted_w", "case_share_target",
               "wt_cases_pre", "wt_cases_post",
               "wt_share_substituted_w", "wt_share_target",
               "log_OR_OA", "log_OR_RA",
               "decomposition_logOR_unweighted", "decomposition_OR_unweighted",
               "decomposition_logOR_weighted", "decomposition_OR_weighted",
               "pooled_naive_logOR", "pooled_naive_OR", "pooled_harmonised_OR",
               "rel_diff_weighted_vs_pooled_pct", "NOTE"),
  value = c(cases_pre, cases_post, w_pre, w_post, wt_pre, wt_post, ww_pre, ww_post,
            log_oa, log_ra, mix_log, exp(mix_log), mix_log_w, exp(mix_log_w),
            log(or_naive_pooled$OR), or_naive_pooled$OR, or_harm_pooled$OR,
            100 * abs(exp(mix_log_w) - or_naive_pooled$OR) / or_naive_pooled$OR, NA_real_),
  note = c(rep("", 18),
           "Exploratory numerical decomposition only; NOT an algebraic identity (OR non-collapsibility)."))
w(mixture, "B2_mixture_identity.tsv")
cat("\n--- B2 exploratory decomposition ---\n"); print(mixture[, .(quantity, value)], row.names = FALSE)

## ------------- B2 : schematic substitution-bias surface (log-OR weighting)
# SCHEMATIC ONLY: geometric (log-OR) weighting of two stratum effects.
# w = share of substituted-disease cases among captured cases.
# This illustrates how the direction of a pooled estimate may vary with the
# substituted-disease effect; it is not fitted to the data and is not used
# for correction.
w_grid   <- seq(0.02, 0.98, length.out = 50)
orS_grid <- seq(0.5, 1.8, length.out = 50)
OR_D <- or_harm_pooled$OR   # pooled harmonised estimate, used as target level
surf <- CJ(w = w_grid, orS = orS_grid)
surf[, log_or_obs := w * log(orS) + (1 - w) * log(OR_D)]
surf[, or_obs := exp(log_or_obs)]
surf[, f := w]              # legacy column name retained for downstream figures
surf[, direction := fifelse(or_obs > 1, "positive",
                    fifelse(or_obs < 1, "negative", "null"))]
w(surf[, .(w, orS, or_obs, log_or_obs, direction, f)], "B2_substitution_surface.tsv")
# boundary w* where or_obs == 1:  w* = ln(OR_D) / (ln(OR_D) - ln(orS))
surf_boundary <- data.table(orS = orS_grid,
  f_null = log(OR_D) / (log(OR_D) - log(orS_grid)))
surf_boundary <- surf_boundary[f_null > 0 & f_null < 1]
w(surf_boundary, "B2_surface_null_boundary.tsv")

## ------------- B3 : illustrative probabilistic bias SCENARIO
# The coding artefact is deterministic (pre-flip code2 = OA, post-flip = RA),
# so no sensitivity/specificity is needed to remove it. What remains is the
# validity of self-reported RA against a clinical reference, which is NOT
# observed here. The following is therefore an illustrative scenario:
#   SENS ~ Beta(mean 0.60, sd 0.15), SPEC ~ Beta(mean 0.97, sd 0.02)
# These values are ASSUMED, chosen to bracket published ranges (Formica 2010:
# sensitivity 61% and specificity >=99% under a DMARD-reinforced definition;
# Peeters 2015: pooled RA sensitivity 0.88 [0.59-0.97], specificity 0.93
# [0.66-0.99]). They are not pooled literature estimates and are not specific
# to NHANES adults.
# Correction uses the simplified non-differential attenuation factor
# (SENS + SPEC - 1) on the log-OR scale, applied to the pooled naive point
# estimate. Sampling uncertainty enters via the design-based SE of that
# estimate; the survey model is NOT refitted. Differential misclassification
# by cycle or exposure is not modelled.
prev_ra <- svyciprop(~I(RA_harmonized == 1), des, method = "logit")
p_hat <- as.numeric(prev_ra)
se_prev <- as.numeric(SE(prev_ra))

M <- 200000
beta_ab <- function(mu, sd) { v <- sd^2; a <- mu * ((mu*(1-mu))/v - 1); b <- (1-mu)*((mu*(1-mu))/v - 1); c(a, b) }
ab_sens <- beta_ab(0.60, 0.15)
ab_spec <- beta_ab(0.97, 0.02)
sens_draw <- rbeta(M, ab_sens[1], ab_sens[2])
spec_draw <- rbeta(M, ab_spec[1], ab_spec[2])
# NOTE (round-2 reproducibility): prev_draw is NOT used in the correction
# formula below (or_true depends only on orobs_draw and atten). It is kept
# because removing this rnorm() call would shift the random-number stream and
# change the published median / 95% simulation interval. See the supplement
# for the explicit disclosure of this unused draw.
prev_draw <- rnorm(M, mean = p_hat, sd = se_prev)
prev_draw <- pmin(pmax(prev_draw, 1e-4), 0.1)
se_or <- (log(or_naive_pooled$hi95) - log(or_naive_pooled$lo95)) / (2 * 1.96)
orobs_draw <- exp(rnorm(M, mean = log(or_naive_pooled$OR), sd = se_or))

atten <- sens_draw + spec_draw - 1
or_true <- exp(log(orobs_draw) / atten)
or_true[!is.finite(or_true)] <- NA
or_true[atten <= 0] <- NA

q <- function(x) quantile(x, c(0.025, 0.5, 0.975), na.rm = TRUE)
q_or_true <- q(or_true)
q_atten   <- q(atten)

pb <- data.table(
  param = c("prevalence_RA", "OR_obs_naive_point", "OR_obs_se_log",
            "SENS_median_assumed", "SENS_lo", "SENS_hi",
            "SPEC_median_assumed", "SPEC_lo", "SPEC_hi",
            "atten_median", "atten_lo", "atten_hi",
            "OR_scenario_median", "OR_scenario_lo", "OR_scenario_hi",
            "OR_reference_postflip_harmonised",
            "NOTE"),
  value = c(p_hat, or_naive_pooled$OR, se_or,
            median(sens_draw), q(sens_draw)[1], q(sens_draw)[3],
            median(spec_draw), q(spec_draw)[1], q(spec_draw)[3],
            q_atten[2], q_atten[1], q_atten[3],
            q_or_true[2], q_or_true[1], q_or_true[3],
            or_ra_harm_post$OR, NA_real_),
  note = c(rep("", 16),
           "Illustrative scenario with ASSUMED priors; report as 95% simulation interval, NOT a confidence interval."))
w(pb, "B3_probabilistic_bias_analysis.tsv")
cat("\n--- B3 illustrative scenario ---\n"); print(pb[, .(param, value)], row.names = FALSE)

cat("\nDONE B2+B3 (v2)\n")
