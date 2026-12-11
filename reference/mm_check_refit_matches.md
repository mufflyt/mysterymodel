# Refuse a refit whose penalty or imputation differs from development

Raises a condition of class `mm_guard_error`, which the resample loop
re-raises instead of counting as a failed resample.

## Usage

``` r
mm_check_refit_matches(model, drawn, dev_penalty)
```

## Arguments

- model:

  The development
  [`mm_model()`](https://mufflyt.github.io/mysterymodel/reference/mm_model.md).

- drawn:

  A model returned by `refit`.

- dev_penalty:

  `mm_penalty_of(model)`.

## Value

`TRUE`, invisibly, or an error.
