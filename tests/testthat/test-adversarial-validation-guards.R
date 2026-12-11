# Hostile inputs for the validation guards: Riley inputs, penalised and
# imputed full-process refits, cluster folds, fit fingerprints, and
# recalibration evaluated on its own fitting rows. Synthetic data only.

guard_fixture <- function(n = 400, seed = 1978) {
  cohort <- mm_synthetic_cohort(n = n, seed = seed)
  project <- mm_project("uds", "event", c("age", "bmi", "sex"),
                        positive_class = 1, cohort = cohort)
  list(cohort = cohort, project = project,
       model = suppressWarnings(mm_model(project, cohort)))
}

# 1. mm_adequacy ---------------------------------------------------------

test_that("mm_adequacy demands to know where the R-squared came from", {
  expect_error(mm_adequacy(n = 500, events = 100, parameters = 5,
                           nagelkerke = 0.2), "r2_source")
  expect_error(mm_adequacy(n = 500, events = 100, parameters = 5,
                           nagelkerke = 0.2, r2_source = "apparent"),
               "allow_apparent")
  a <- mm_adequacy(n = 500, events = 100, parameters = 5, nagelkerke = 0.2,
                   r2_source = "apparent", allow_apparent = TRUE)
  expect_equal(a$r2_source, "apparent")
  expect_match(paste(capture.output(print(a)), collapse = " "),
               "apparent R2")
  expect_error(mm_adequacy(n = 500, events = 100, parameters = 5,
                           nagelkerke = 0.2, r2_source = "guessed"))
})

test_that("selection requires candidate parameters, never fewer than fitted", {
  expect_error(mm_adequacy(n = 500, events = 100, parameters = 5,
                           nagelkerke = 0.2, r2_source = "anticipated",
                           selected = TRUE), "candidate_parameters")
  for (bad in list(4, NA_real_, c(6, 7), "9")) {
    expect_error(mm_adequacy(n = 500, events = 100, parameters = 5,
                             nagelkerke = 0.2, r2_source = "anticipated",
                             candidate_parameters = bad),
                 "candidate_parameters")
  }
})

test_that("more candidates and a lower R-squared each raise the requirement", {
  base <- mm_adequacy(n = 1000, events = 300, parameters = 34,
                      nagelkerke = 0.338, r2_source = "anticipated")
  more <- mm_adequacy(n = 1000, events = 300, parameters = 34,
                      nagelkerke = 0.338, r2_source = "anticipated",
                      candidate_parameters = 41, selected = TRUE)
  both <- mm_adequacy(n = 1000, events = 300, parameters = 34,
                      nagelkerke = 0.338 * 0.8, r2_source = "adjusted",
                      candidate_parameters = 41, selected = TRUE)
  expect_gt(more$required_n, base$required_n)
  expect_gt(both$required_n, more$required_n)
  expect_equal(more$candidate_parameters, 41L)
  expect_equal(more$parameters, 34L)
  # The requirement uses candidates: equal to a fit that kept all 41.
  kept <- mm_adequacy(n = 1000, events = 300, parameters = 41,
                      nagelkerke = 0.338, r2_source = "anticipated")
  expect_equal(more$required_n, kept$required_n)
})

test_that("mm_model reports an adjusted R-squared, below the apparent one", {
  f <- guard_fixture(n = 1500)
  a <- f$model$adequacy
  expect_equal(a$r2_source, "adjusted")
  expect_lt(a$nagelkerke, unname(f$model$fit$stats[["R2"]]))
})

# 2. full process: penalty and imputation --------------------------------

penalise <- function(m, value) {
  m$fit$penalty.matrix <- matrix(value, 1, 1)
  m
}

test_that("a penalised model is refused without a re-tuning refit", {
  f <- guard_fixture()
  pm <- penalise(f$model, 2)
  expect_error(mysterymodel:::mm_full_process(pm, f$cohort, B = 5),
               "penalised")
  same <- function(project, draw) pm
  expect_error(mysterymodel:::mm_full_process(pm, f$cohort, B = 5,
                                              refit = same),
               "retune = TRUE")
})

test_that("retune = TRUE with an unpenalised refit is refused", {
  f <- guard_fixture()
  pm <- penalise(f$model, 2)
  plain <- function(project, draw) suppressWarnings(mm_model(project, draw))
  expect_error(mysterymodel:::mm_full_process(pm, f$cohort, B = 5,
                                              refit = plain, retune = TRUE),
               "unpenalised")
})

test_that("a re-tuning refit runs, and a frozen penalty warns", {
  f <- guard_fixture()
  pm <- penalise(f$model, 2)
  retuned <- function(project, draw) {
    penalise(suppressWarnings(mm_model(project, draw)),
             stats::runif(1, 1, 3))
  }
  expect_no_error(suppressWarnings(
    mysterymodel:::mm_full_process(pm, f$cohort, B = 5, refit = retuned,
                                   retune = TRUE)))
  frozen <- function(project, draw) {
    penalise(suppressWarnings(mm_model(project, draw)), 2)
  }
  expect_warning(mysterymodel:::mm_full_process(pm, f$cohort, B = 5,
                                                refit = frozen,
                                                retune = TRUE),
                 "every resample's penalty")
})

test_that("imputation settings must match in every resample", {
  f <- guard_fixture()
  im <- f$model
  im$imputation <- list(m = 5, maxit = 10, selection = "across")
  expect_error(mysterymodel:::mm_full_process(im, f$cohort, B = 5),
               "imputed")
  refit_with <- function(m, maxit) function(project, draw) {
    out <- suppressWarnings(mm_model(project, draw))
    out$imputation <- list(m = m, maxit = maxit, selection = "across")
    out
  }
  expect_no_error(suppressWarnings(mysterymodel:::mm_full_process(
    im, f$cohort, B = 5, refit = refit_with(5, 10))))
  expect_error(mysterymodel:::mm_full_process(
    im, f$cohort, B = 5, refit = refit_with(3, 10)), "m = 3")
  expect_error(mysterymodel:::mm_full_process(
    im, f$cohort, B = 5, refit = refit_with(5, 5)), "maxit = 5")
  # A mismatch only in the resamples, not on the development rows, must
  # still stop rather than be counted as a failed resample.
  calls <- 0L
  drift <- function(project, draw) {
    calls <<- calls + 1L
    refit_with(if (calls > 1L) 2 else 5, 10)(project, draw)
  }
  expect_error(mysterymodel:::mm_full_process(im, f$cohort, B = 5,
                                              refit = drift), "m = 2")
})

test_that("selection on a single imputation is refused", {
  f <- guard_fixture()
  im <- f$model
  im$imputation <- list(m = 5, maxit = 10, selection = "single")
  expect_error(mysterymodel:::mm_full_process(im, f$cohort, B = 5),
               "single imputed")
})

# 3. folds by cluster ----------------------------------------------------

test_that("folds keep every unit whole", {
  d <- data.frame(id = rep(c("a", "b", "c", "d", "e", "f"), times = 1:6),
                  x = 1:21)
  set.seed(1)
  folds <- mysterymodel:::mm_folds(d, 3, "id")
  expect_length(folds, nrow(d))
  expect_true(all(tapply(folds, d$id, function(f) length(unique(f))) == 1L))
  expect_setequal(unique(folds), 1:3)
})

test_that("fold helpers refuse hostile input", {
  d <- data.frame(id = c("a", "a", "b", NA), x = 1:4)
  expect_error(mysterymodel:::mm_folds(d, 2), "cluster_id")
  expect_error(mysterymodel:::mm_folds(d, 2, "nope"), "cluster_id")
  expect_error(mysterymodel:::mm_folds(d, 2, "id"), "no id")
  d2 <- data.frame(id = c("a", "a", "b"), x = 1:3)
  expect_error(mysterymodel:::mm_folds(d2, 3, "id"), "whole number")
  expect_error(mysterymodel:::mm_folds(d2, 1, "id"), "whole number")
  expect_error(mysterymodel:::mm_folds(d2, 1.5, "id"), "whole number")
  expect_error(mysterymodel:::mm_folds(d2[0, ], 2, "id"), "whole number")
  expect_error(mysterymodel:::mm_check_folds(c(1, 2, 1), c("a", "a", "b")),
               "span more than one fold")
  expect_error(mysterymodel:::mm_check_folds(1:2, "a"), "fold")
})

# 4. apparent and correction from the same fit ---------------------------

test_that("apparent and optimism pair only within one fit", {
  f <- guard_fixture()
  other <- suppressWarnings(mm_model(
    mm_project("uds", "event", c("age", "bmi"), positive_class = 1,
               cohort = f$cohort), f$cohort))
  a <- suppressWarnings(mysterymodel:::mm_full_process(f$model, f$cohort,
                                                       B = 5))
  b <- suppressWarnings(mysterymodel:::mm_full_process(other, f$cohort,
                                                       B = 5))
  pair <- mysterymodel:::mm_performance_pair(a)
  expect_s3_class(pair, "mm_performance_pair")
  expect_equal(pair$corrected[c("c_stat", "brier")],
               a$corrected[c("c_stat", "brier")])
  expect_error(mysterymodel:::mm_performance_pair(a, b), "different fits")
  a$fingerprint <- NULL
  expect_error(mysterymodel:::mm_performance_pair(a), "fingerprint")
})

# 5. recalibration report ------------------------------------------------

test_that("a recalibration is not evaluated on its own fitting rows", {
  set.seed(7)
  lp <- stats::rnorm(600)
  y <- stats::rbinom(600, 1, stats::plogis(0.5 + 0.8 * lp))
  fit_rows <- 1:300
  r <- mm_recal_slope(lp[fit_rows], y[fit_rows], row_id = fit_rows)
  expect_error(mm_recal_report(r, lp[fit_rows], y[fit_rows]),
               "fitted on")
  expect_error(mm_recal_report(r, lp[250:400], y[250:400], row_id = 250:400),
               "51 evaluation row")
  out <- mm_recal_report(r, lp[-fit_rows], y[-fit_rows], row_id = 301:600)
  expect_equal(nrow(out), 1L)
  expect_true(is.finite(out$cal_slope))
  ri <- mm_recal_intercept(lp[fit_rows], y[fit_rows])
  expect_error(mm_recal_report(ri, lp[fit_rows], y[fit_rows]), "fitted on")
  expect_error(mm_recal_report(list(a = 0), lp, y), "no record")
  expect_error(mm_recal_slope(lp, y, row_id = 1:3), "row_id")
})

test_that("a correction with no outcome variation cannot be reported", {
  r <- mm_recal_slope(c(0.1, 0.2, 0.3), c(1, 1, 1))
  expect_error(mm_recal_report(r, c(0, 1), c(0, 1)), "no record|finite")
})

# 6. ports ----------------------------------------------------------------

test_that("mm_decision_curve names a numeric outcome that is not 0/1", {
  for (bad in list(c(0, 1, 2, 1), c(0, 2, 2, 0), c(1.5, 0, 1, 0))) {
    expect_error(mm_decision_curve(bad, c(0.1, 0.2, 0.3, 0.4)),
                 "must be 0/1, logical, or a two-level factor")
  }
  expect_no_error(mm_decision_curve(c(0, 1, NA, 1), c(0.1, 0.2, 0.3, 0.4),
                                    thresholds = 0.1))
})

test_that("mm_recal_apply refuses a slope at or below zero", {
  for (b in c(0, -0.5, -1e-12)) {
    expect_error(mm_recal_apply(0, a = 0, b = b), "at or below zero")
  }
})
