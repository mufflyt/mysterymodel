# The old nomogram called rms::calibrate(fit, b = 1000). Lowercase `b` was
# swallowed by `...`, the default B = 40 ran, and the paper said 1000. These
# tests build real rms objects on synthetic data and check the count is read
# back, not assumed.

ru_fit <- function(seed = 7, n = 200) {
  set.seed(seed)
  x <- stats::rnorm(n)
  y <- stats::rbinom(n, 1, stats::plogis(x))
  d <- data.frame(x = x, y = y)
  dd <- rms::datadist(d)
  old <- options(datadist = dd)
  on.exit(options(old))
  rms::lrm(y ~ x, data = d, x = TRUE, y = TRUE)
}

test_that("a calibrate() run with the b = typo is an error", {
  fit <- ru_fit()
  set.seed(1)
  utils::capture.output(cal <- suppressWarnings(rms::calibrate(fit, b = 1000)))
  expect_equal(attr(cal, "B"), 40)
  expect_error(mm_assert_resamples_used(cal, 1000),
               "ran 40 resamples, not the 1000")
})

test_that("calibrate() with B honoured passes and returns the count", {
  fit <- ru_fit()
  set.seed(1)
  cal <- rms::calibrate(fit, B = 30)
  expect_identical(mm_assert_resamples_used(cal, 30), 30L)
})

test_that("validate() with B honoured passes and returns the count", {
  fit <- ru_fit()
  set.seed(1)
  val <- rms::validate(fit, B = 25)
  expect_null(attr(val, "B"))  # the "B" row is the Brier score, not a count
  expect_identical(mm_assert_resamples_used(val, 25), 25L)
  expect_no_warning(mm_assert_resamples_used(val, 25))
})

test_that("more resamples than requested is an error", {
  fit <- ru_fit()
  set.seed(1)
  val <- rms::validate(fit, B = 40)
  expect_error(mm_assert_resamples_used(val, 20), "more than the 20")
})

test_that("failed resamples follow the four-fifths rule of mm_min_resamples", {
  fit <- ru_fit()
  set.seed(1)
  val <- rms::validate(fit, B = 20)
  short <- val
  short[, "n"] <- 15  # 15 of 20 is below ceiling(0.8 * 20) = 16
  expect_warning(out <- mm_assert_resamples_used(short, 20),
                 "rms fitted only 15 of 20")
  expect_identical(out, 15L)
  edge <- val
  edge[, "n"] <- 16  # exactly four fifths is adequate, silently
  expect_no_warning(expect_identical(mm_assert_resamples_used(edge, 20), 16L))
})

test_that("calibrate()'s per-point NAs do not read as failed resamples", {
  fit <- ru_fit()
  set.seed(1)
  cal <- rms::calibrate(fit, B = 30)
  cal[1, "n"] <- 3  # one point missing in most resamples
  expect_no_warning(expect_identical(mm_assert_resamples_used(cal, 30), 30L))
})

test_that("an object with no count cannot be passed off as checked", {
  fit <- ru_fit()
  set.seed(1)
  val <- rms::validate(fit, B = 10)
  expect_error(mm_assert_resamples_used(val[, colnames(val) != "n"], 10),
               "no `n` column")
  nas <- val
  nas[, "n"] <- NA
  expect_error(mm_assert_resamples_used(nas, 10), "no `n` column")
  expect_error(mm_assert_resamples_used(val, 0), "At least one resample")
})

test_that("mm_validate() refuses b = and names B", {
  cohort <- mm_synthetic_cohort(n = 200, seed = 3)
  project <- mm_project("uds", "event", c("age", "bmi", "sex"),
                        cohort = cohort, seed = 11)
  model <- suppressWarnings(mm_model(project, cohort))
  expect_error(mm_validate(model, cohort, b = 1000),
               "`b` \\(did you mean `B`\\?\\)")
  expect_error(mm_validate(model, cohort, Full_Process = TRUE),
               "did you mean `full_process`")
  expect_error(mm_validate(model, cohort, 20, FALSE, NULL, FALSE, 5),
               "an unnamed argument")
  # a stray positional value landing in `retune` is refused, not coerced
  expect_error(mm_validate(model, cohort, 20, FALSE, NULL, 5),
               "`retune` must be TRUE or FALSE")
  expect_error(mm_validate(model, cohort, nonsense = 1),
               "Unknown argument\\(s\\): `nonsense`\\.")
})

test_that("mm_validate() reports the count rms actually used", {
  cohort <- mm_synthetic_cohort(n = 200, seed = 3)
  project <- mm_project("uds", "event", c("age", "bmi", "sex"),
                        cohort = cohort, seed = 11)
  model <- suppressWarnings(mm_model(project, cohort))
  v <- mm_validate(model, cohort, B = 12)
  expect_identical(v$fixed_model$fitted, 12L)
  expect_true(v$fixed_model$adequate)
})
