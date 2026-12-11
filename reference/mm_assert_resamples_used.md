# Check that rms ran the resamples it was asked for

Reads the number of resamples actually used from an
[`rms::validate()`](https://rdrr.io/pkg/rms/man/validate.html) or
[`rms::calibrate()`](https://rdrr.io/pkg/rms/man/calibrate.html) result
and compares it with `requested`. rms records it in two places:
`calibrate()` stores the `B` it ran as `attr(, "B")`, and both return an
`n` column counting, per index, the resamples that fitted and gave a
non-missing value. A `validate()` object has no `B` attribute (its row
named `"B"` is the Brier score), so there only the count is available.

## Usage

``` r
mm_assert_resamples_used(obj, requested)
```

## Arguments

- obj:

  A `validate` or `calibrate` object from rms.

- requested:

  The `B` that was asked for, checked by
  [`mm_check_resamples()`](https://mufflyt.github.io/mysterymodel/reference/mm_check_resamples.md).

## Value

The resamples used, as an integer, invisibly.

## Details

- `attr(, "B")` different from `requested` is an error: rms ran another
  number, the signature of an argument lost in `...`.

- More resamples counted than requested is an error, for the same
  reason.

- Fewer counted than requested means some failed to fit. Below four
  fifths
  ([`mm_min_resamples()`](https://mufflyt.github.io/mysterymodel/reference/mm_min_resamples.md))
  that is a warning, the rule
  [`mm_validate()`](https://mufflyt.github.io/mysterymodel/reference/mm_validate.md)
  and
  [`mm_full_process()`](https://mufflyt.github.io/mysterymodel/reference/mm_full_process.md)
  already apply; above it the count is returned for the caller to
  disclose.

- No readable count is an error, since nothing can then be checked.
