# Apparent and optimism-corrected performance, from one fit only

Pairs the apparent metrics of `apparent_from` with the optimism of
`correction_from`, and refuses when the two came from different fits:
subtracting one model's optimism from another's apparent figure yields a
number that is wrong in no visible way.

## Usage

``` r
mm_performance_pair(apparent_from, correction_from = apparent_from)
```

## Arguments

- apparent_from, correction_from:

  Results of
  [`mm_full_process()`](https://mufflyt.github.io/mysterymodel/reference/mm_full_process.md).

- correction_from:

  Defaults to `apparent_from`.

## Value

An object of class `mm_performance_pair`.
