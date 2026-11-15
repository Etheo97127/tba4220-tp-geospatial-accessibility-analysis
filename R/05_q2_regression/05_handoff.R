# 05_q2_regression/05_handoff.R -------------------------------------------------
# C5, the H7 hand-off to Q3. (1) How much of the explained variance is density
# alone, and so whether Q3 clusters on raw or density-adjusted scores, by the
# threshold fixed before any clustering (decision 1, DENSITY_SHARE_MAX).
# (2) Density-adjusted category scores: residuals of each score on log density.
# (3) [switched off] The final model's residuals, against which Q3 tested
# under-service (H0(b)).
# "Under-served" means a score below what the predictors alone imply, so for a
# lag model the residual is the reduced form y - (I - rho W)^-1 X beta, not the
# innovation y - rho W y - X beta (which would count neighbours' observed scores
# as part of the prediction). For an error model it is y - X beta.
#
# H0(b), Q3's residual test, is switched off (2026-11-15): its groups are cut by
# score level, so it rejects by construction, and the report no longer uses it.
# Lines marked "[H0(b) off]" are kept as comments; remove the marker to restore
# the residual hand-off (and the matching lines in 06_q3_typology/01_inputs.R
# and 04_tests.R).

source("R/00_setup.R")
# [H0(b) off] library(spdep)        # listw2mat(), for the residual only
# [H0(b) off] library(spatialreg)   # coef() on the lag/error fits, for the residual only

mod   <- readRDS(file.path(DIR_INT, "q2_model.rds"))
# [H0(b) off] nbobj <- readRDS(file.path(DIR_PROC, "q1_neighbours.rds"))

dat <- mod$data
r2_full    <- summary(mod$ols)$r.squared
r2_density <- summary(lm(score ~ log_density, data = dat))$r.squared
share      <- r2_density / r2_full
cluster_on <- if (share > DENSITY_SHARE_MAX) "adjusted" else "raw"

adjusted <- dat %>% select(subzone_c)
for (k in CATEGORIES) {
  adjusted[[paste0("score_", k, "_adj")]] <- residuals(lm(reformulate("log_density", paste0("score_", k)), data = dat))
}

# [H0(b) off] reduced_form_residual <- function(mod, dat, lw) {
# [H0(b) off]   X <- model.matrix(formula(mod$ols), dat)
# [H0(b) off]   y <- dat$score
# [H0(b) off]   switch(mod$final,
# [H0(b) off]          ols   = as.numeric(residuals(mod$ols)),
# [H0(b) off]          error = as.numeric(y - X %*% coef(mod$sem)[colnames(X)]),
# [H0(b) off]          lag   = {
# [H0(b) off]            W <- listw2mat(lw)
# [H0(b) off]            fitted <- solve(diag(nrow(W)) - mod$slm$rho * W, X %*% coef(mod$slm)[colnames(X)])
# [H0(b) off]            as.numeric(y - fitted)
# [H0(b) off]          })
# [H0(b) off] }

# [H0(b) off] stopifnot(identical(dat$subzone_c, nbobj$subzone_c))
# [H0(b) off] resid <- tibble(subzone_c = dat$subzone_c,
# [H0(b) off]                 residual = reduced_form_residual(mod, dat, nbobj$lw_queen),
# [H0(b) off]                 model = mod$final)

write_csv(tibble(r2_density = r2_density, r2_full = r2_full, density_share = share,
                 threshold = DENSITY_SHARE_MAX, q3_clusters_on = cluster_on) %>%
            mutate(across(where(is.numeric), ~ round(.x, 4))),
          file.path(DIR_TAB, "q2_density_share.csv"))
write_csv(adjusted %>% mutate(across(-subzone_c, ~ round(.x, 4))), file.path(DIR_PROC, "q2_adjusted_scores.csv"))
# [H0(b) off] write_csv(resid %>% mutate(residual = round(residual, 4)), file.path(DIR_PROC, "q2_residuals.csv"))
# [H0(b) off] log_step("density alone explains R2 ", round(r2_density, 3), " of ", round(r2_full, 3), " (share ",
# [H0(b) off]          round(share, 2), ", threshold ", DENSITY_SHARE_MAX, "): Q3 clusters on ", cluster_on,
# [H0(b) off]          " scores; residuals from the ", mod$final, " model")
log_step("density alone explains R2 ", round(r2_density, 3), " of ", round(r2_full, 3), " (share ",
         round(share, 2), ", threshold ", DENSITY_SHARE_MAX, "): Q3 clusters on ", cluster_on, " scores")
