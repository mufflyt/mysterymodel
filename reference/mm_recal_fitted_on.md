# Which rows a correction was fitted on

Which rows a correction was fitted on

## Usage

``` r
mm_recal_fitted_on(lp, y, row_id, keep)
```

## Arguments

- lp, y:

  The linear predictors and 0/1 outcomes before dropping.

- row_id:

  Row identifiers, or `NULL`.

- keep:

  The rows used.

## Value

A list: `row_id` (or `NULL`) and `fingerprint`.
