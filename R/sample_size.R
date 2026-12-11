#' Is the development sample adequate for the parameters spent
#'
#' Reports what the specification asks a prediction model to disclose about
#' its own size: rows, events, prevalence, the number of candidate parameters
#' including spline and interaction terms, the expected shrinkage, and the
#' development sample a model of this shape would need.
#'
#' The gate is the Riley requirement from [pmsampsize::pmsampsize()], not the
#' events-per-parameter rule. Events per parameter is reported because readers
#' expect it, and labelled as description rather than as the criterion, which
#' is what the specification asks for.
#'
#' One circularity is disclosed rather than hidden. The required sample size
#' depends on the model's explanatory performance, which before fitting is a
#' guess and after fitting is an estimate from the very data whose adequacy is
#' in question. The apparent R-squared of the fitted model is optimistic and
#' makes the requirement too lenient, so it is refused unless
#' `allow_apparent = TRUE`, and `r2_source` is printed beside the figure.
#' [mm_model()] passes the apparent value shrunk by the heuristic shrinkage
#' factor (Riley et al. 2020), labelled "adjusted".
#'
#' The parameter count is the CANDIDATE count. A model whose terms were
#' selected spent the degrees of freedom of every term it considered, not only
#' of those it kept, so `selected = TRUE` requires `candidate_parameters`, and
#' a candidate count below the fitted count is refused.
#'
#' @param n Development rows the model was fitted on, which is not the same as
#'   the rows it was handed when any are incomplete. [mm_model()] reads this
#'   back off the fit for that reason.
#' @param events Outcome events among those rows.
#' @param parameters Non-intercept parameters of the fitted model.
#' @param nagelkerke Nagelkerke R-squared, of the kind `r2_source` names.
#' @param likelihood_ratio Model likelihood ratio chi-squared.
#' @param shrinkage Target shrinkage for the requirement, conventionally 0.9.
#' @param r2_source Where `nagelkerke` came from: `"anticipated"` (from outside
#'   these data), `"adjusted"` (optimism-adjusted) or `"apparent"`. Required.
#' @param allow_apparent `TRUE` to accept an apparent R-squared anyway.
#' @param candidate_parameters Parameters considered before any selection.
#'   Defaults to `parameters`, and is required when `selected = TRUE`.
#' @param selected Whether the fitted terms were chosen from a larger set.
#'
#' @return An object of class `mm_adequacy`.
#' @keywords internal
mm_adequacy <- function(n, events, parameters, nagelkerke,
                        likelihood_ratio = NA_real_, shrinkage = 0.9,
                        r2_source = c("anticipated", "adjusted", "apparent"),
                        allow_apparent = FALSE, candidate_parameters = NULL,
                        selected = FALSE) {
  if (missing(r2_source)) {
    stop("mm_adequacy(): `r2_source` is required: say whether the R-squared ",
         "is \"anticipated\", \"adjusted\" or \"apparent\". The Riley ",
         "requirement read off an apparent R-squared is too lenient.",
         call. = FALSE)
  }
  r2_source <- match.arg(r2_source)
  if (r2_source == "apparent" && !isTRUE(allow_apparent)) {
    stop("mm_adequacy(): an apparent R-squared overstates what the model ",
         "will explain on new data and understates the sample it needs. ",
         "Pass an anticipated or optimism-adjusted R-squared, or set ",
         "`allow_apparent = TRUE` to report it labelled as apparent.",
         call. = FALSE)
  }
  if (isTRUE(selected) && is.null(candidate_parameters)) {
    stop("mm_adequacy(): the terms were selected, so the requirement needs ",
         "`candidate_parameters`, the parameters considered before ",
         "selection. The fitted count omits the degrees of freedom spent on ",
         "terms that were tried and dropped.", call. = FALSE)
  }
  if (is.null(candidate_parameters)) candidate_parameters <- parameters
  if (!is.numeric(candidate_parameters) || length(candidate_parameters) != 1L ||
      is.na(candidate_parameters) || candidate_parameters < parameters) {
    stop("mm_adequacy(): `candidate_parameters` (",
         paste(candidate_parameters, collapse = ", "), ") must be one number ",
         "at least the ", parameters, " fitted parameter(s): selection cannot ",
         "consider fewer terms than it keeps.", call. = FALSE)
  }
  prevalence <- events / n

  # Heuristic shrinkage, Van Houwelingen and le Cessie: the fraction of the
  # model's apparent signal that is not explained by its own degrees of
  # freedom. Below about 0.9 the coefficients are expected to be overfitted
  # by more than a tenth.
  # Length-zero as well as NA: a fit that did not converge has no
  # `Model L.R.` in its stats at all, and `||` on that gives an error whose
  # message names nothing. An uncomputable shrinkage is reported, not raised.
  heuristic <- if (length(likelihood_ratio) != 1L ||
                   is.na(likelihood_ratio) || likelihood_ratio <= 0) {
    NA_real_
  } else {
    (likelihood_ratio - parameters) / likelihood_ratio
  }

  required <- tryCatch({
    out <- utils::capture.output(
      res <- pmsampsize::pmsampsize(
        type = "b", nagrsquared = nagelkerke,
        parameters = candidate_parameters,
        shrinkage = shrinkage, prevalence = prevalence))
    list(n = res$sample_size, events = res$events)
  }, error = function(e) list(n = NA_real_, events = NA_real_))

  short_by <- if (is.na(required$n)) NA_real_ else required$n - n
  adequate <- !is.na(short_by) && short_by <= 0

  reason <- if (is.na(short_by)) {
    "the requirement could not be computed for these inputs"
  } else if (adequate) {
    sprintf("%d rows meets the %d a model of %d parameter(s) needs",
            as.integer(n), as.integer(ceiling(required$n)),
            as.integer(candidate_parameters))
  } else {
    sprintf(paste("%d rows is %d short of the %d a model of %d",
                  "parameter(s) needs at %.1f%% prevalence for %.0f%%",
                  "shrinkage"),
            as.integer(n), as.integer(ceiling(short_by)),
            as.integer(ceiling(required$n)),
            as.integer(candidate_parameters), 100 * prevalence, 100 * shrinkage)
  }

  structure(list(n = as.integer(n), events = as.integer(events),
                 prevalence = prevalence,
                 parameters = as.integer(parameters),
                 candidate_parameters = as.integer(candidate_parameters),
                 selected = isTRUE(selected),
                 r2_source = r2_source,
                 events_per_parameter = events / parameters,
                 nagelkerke = nagelkerke,
                 heuristic_shrinkage = heuristic,
                 required_n = required$n,
                 required_events = required$events,
                 short_by = short_by,
                 # Which target produced `required_n`. Read by nothing in the
                 # package, and kept because `shrinkage` is the caller's to
                 # set: the requirement means nothing without the assumption
                 # it was computed under, and `reason` names it only when the
                 # sample falls short.
                 target_shrinkage = shrinkage,
                 adequate = adequate, reason = reason),
            class = "mm_adequacy")
}

#' @export
print.mm_adequacy <- function(x, ...) {
  cat("<mm_adequacy>  adequate: ", x$adequate, "\n", sep = "")
  cat("  development ", x$n, " rows, ", x$events, " events (",
      sprintf("%.1f%%", 100 * x$prevalence), ")\n", sep = "")
  cat("  parameters  ", x$parameters, " non-intercept, ",
      sprintf("%.1f", x$events_per_parameter),
      " events each (description, not the criterion)\n", sep = "")
  if (!is.na(x$heuristic_shrinkage)) {
    cat("  shrinkage   ", sprintf("%.3f", x$heuristic_shrinkage),
        " expected, heuristic\n", sep = "")
  }
  if (!is.na(x$required_n)) {
    cat("  requires    ", as.integer(ceiling(x$required_n)), " rows, ",
        as.integer(ceiling(x$required_events)), " events (Riley, ",
        x$candidate_parameters, " candidate parameter(s), ", x$r2_source,
        " R2 of ", sprintf("%.3f", x$nagelkerke), ")\n", sep = "")
  }
  cat("  ", x$reason, "\n", sep = "")
  invisible(x)
}
