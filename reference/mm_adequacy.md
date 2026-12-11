# Is the development sample adequate for the parameters spent

Reports what the specification asks a prediction model to disclose about
its own size: rows, events, prevalence, the number of candidate
parameters including spline and interaction terms, the expected
shrinkage, and the development sample a model of this shape would need.

## Usage

``` r
mm_adequacy(
  n,
  events,
  parameters,
  nagelkerke,
  likelihood_ratio = NA_real_,
  shrinkage = 0.9,
  r2_source = c("anticipated", "adjusted", "apparent"),
  allow_apparent = FALSE,
  candidate_parameters = NULL,
  selected = FALSE
)
```

## Arguments

- n:

  Development rows the model was fitted on, which is not the same as the
  rows it was handed when any are incomplete.
  [`mm_model()`](https://mufflyt.github.io/mysterymodel/reference/mm_model.md)
  reads this back off the fit for that reason.

- events:

  Outcome events among those rows.

- parameters:

  Non-intercept parameters of the fitted model.

- nagelkerke:

  Nagelkerke R-squared, of the kind `r2_source` names.

- likelihood_ratio:

  Model likelihood ratio chi-squared.

- shrinkage:

  Target shrinkage for the requirement, conventionally 0.9.

- r2_source:

  Where `nagelkerke` came from: `"anticipated"` (from outside these
  data), `"adjusted"` (optimism-adjusted) or `"apparent"`. Required.

- allow_apparent:

  `TRUE` to accept an apparent R-squared anyway.

- candidate_parameters:

  Parameters considered before any selection. Defaults to `parameters`,
  and is required when `selected = TRUE`.

- selected:

  Whether the fitted terms were chosen from a larger set.

## Value

An object of class `mm_adequacy`.

## Details

The gate is the Riley requirement from
[`pmsampsize::pmsampsize()`](https://rdrr.io/pkg/pmsampsize/man/pmsampsize.html),
not the events-per-parameter rule. Events per parameter is reported
because readers expect it, and labelled as description rather than as
the criterion, which is what the specification asks for.

One circularity is disclosed rather than hidden. The required sample
size depends on the model's explanatory performance, which before
fitting is a guess and after fitting is an estimate from the very data
whose adequacy is in question. The apparent R-squared of the fitted
model is optimistic and makes the requirement too lenient, so it is
refused unless `allow_apparent = TRUE`, and `r2_source` is printed
beside the figure.
[`mm_model()`](https://mufflyt.github.io/mysterymodel/reference/mm_model.md)
passes the apparent value shrunk by the heuristic shrinkage factor
(Riley et al. 2020), labelled "adjusted".

The parameter count is the CANDIDATE count. A model whose terms were
selected spent the degrees of freedom of every term it considered, not
only of those it kept, so `selected = TRUE` requires
`candidate_parameters`, and a candidate count below the fitted count is
refused.
