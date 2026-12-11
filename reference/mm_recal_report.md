# Evaluate a recalibration on rows it was not fitted on

Applies `a` and `b` from
[`mm_recal_intercept()`](https://mufflyt.github.io/mysterymodel/reference/mm_recal_intercept.md)
or
[`mm_recal_slope()`](https://mufflyt.github.io/mysterymodel/reference/mm_recal_slope.md)
to `lp` and reports the calibration intercept, slope, c-statistic and
Brier score of the corrected probabilities. A correction scored on the
rows it was fitted on is calibrated by construction, so this refuses
when the evaluation rows are the fitting rows (same data fingerprint) or
share any `row_id` with them. Without row ids only an identical sample
is detected; pass `row_id` to both calls to catch partial overlap.

## Usage

``` r
mm_recal_report(recal, lp, y, positive = NULL, row_id = NULL)
```

## Arguments

- recal:

  A result of
  [`mm_recal_intercept()`](https://mufflyt.github.io/mysterymodel/reference/mm_recal_intercept.md)
  or
  [`mm_recal_slope()`](https://mufflyt.github.io/mysterymodel/reference/mm_recal_slope.md).

- lp:

  Linear predictors from the FROZEN model, not refitted here. For an
  [`mm_model()`](https://mufflyt.github.io/mysterymodel/reference/mm_model.md)
  these are `fitted(model, scale = "link")` on new rows.

- y:

  The observed outcome, in any form
  [`mm_model()`](https://mufflyt.github.io/mysterymodel/reference/mm_model.md)
  accepts.

- positive:

  The level that means the event, as in
  [`mm_project()`](https://mufflyt.github.io/mysterymodel/reference/mm_project.md).

- row_id:

  Optional identifiers of the rows, one per element of `lp`. Recorded so
  `mm_recal_report()` can refuse to evaluate the correction on any of
  the rows it was fitted on.

## Value

A one-row data frame of metrics with a `note`.

## Examples

``` r
cohort <- mm_synthetic_cohort(n = 800, seed = 9)
fit <- suppressWarnings(mm_model(
  mm_project("recal", "event", c("age", "bmi"),
             positive_class = 1, cohort = cohort), cohort))
lp <- as.numeric(fit$fit$linear.predictors)
half <- seq_len(400)
r <- mm_recal_slope(lp[half], cohort$event[half], positive = 1,
                    row_id = half)
mm_recal_report(r, lp[-half], cohort$event[-half], positive = 1,
                row_id = seq(401, 800))
#>                            basis   n events non_events    c_stat   c_lower
#> 1 recalibrated, independent rows 400     44        356 0.5856742 0.4907446
#>     c_upper cal_intercept cal_slope     brier brier_ref brier_scaled
#> 1 0.6806037    -0.2183811  0.875924 0.0975799    0.0979  0.003269625
#>                                                                                                                           note
#> 1 a +0.2403, b 1.0698, applied to 400 row(s) with no row in common. 95% DeLong interval, from 44 event(s) and 356 non-event(s)
```
