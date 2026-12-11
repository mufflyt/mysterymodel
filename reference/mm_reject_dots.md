# Refuse arguments a wrapper would otherwise pass on or drop

`rms::calibrate(fit, b = 1000)` ran the default 40 resamples while the
paper said 1000: lowercase `b` is not `B`, and `...` swallowed it. A
wrapper that has a `...` calls this first, so a misspelt argument is an
error naming the one that was meant rather than a silent default.

## Usage

``` r
mm_reject_dots(..., allowed)
```

## Arguments

- ...:

  What the caller passed through `...`.

- allowed:

  The wrapper's own argument names, matched against case- insensitively
  to suggest the intended one.

## Value

`NULL`, invisibly, when `...` is empty.
