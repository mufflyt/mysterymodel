#' Draw one bootstrap resample, by patient when a cluster is declared
#'
#' With repeated observations on the same patient, resampling rows treats two
#' visits by one person as two independent facts. That narrows every interval
#' it touches. When the project declares a cluster, whole patients are drawn
#' instead, which is what the specification's clustered design asks for.
#'
#' @param cohort Rows to resample.
#' @param cluster_id Column naming the patient, or `NULL` for row-level.
#'
#' @return Integer row indices, with replacement.
#' @keywords internal
mm_resample <- function(cohort, cluster_id = NULL) {
  n <- nrow(cohort)
  if (is.null(cluster_id)) {
    return(sample.int(n, n, replace = TRUE))
  }
  if (!cluster_id %in% names(cohort)) {
    stop("`", cluster_id, "` is not a column of the cohort, so patients ",
         "cannot be resampled as units.", call. = FALSE)
  }
  ids <- as.character(cohort[[cluster_id]])
  if (anyNA(ids)) {
    stop(sum(is.na(ids)), " row(s) have no ", cluster_id, ". An ",
         "unidentified row cannot be assigned to a patient, and dropping ",
         "it silently would change the cohort.", call. = FALSE)
  }
  by_id <- split(seq_len(n), ids)
  drawn <- sample(names(by_id), length(by_id), replace = TRUE)
  unlist(by_id[drawn], use.names = FALSE)
}

#' Assign cross-validation folds by cluster, never by row
#'
#' Every row of one cluster (an applicant, a patient) goes to the same fold,
#' so no unit is trained on and tested on at once. `cluster_id` is required:
#' to fold by row, name a column that is unique per row, which makes the
#' assumption visible.
#'
#' @param cohort Rows to fold.
#' @param k Number of folds.
#' @param cluster_id Column naming the unit.
#' @return An integer fold, one per row.
#' @keywords internal
mm_folds <- function(cohort, k, cluster_id) {
  if (missing(cluster_id) || !is.character(cluster_id) ||
      length(cluster_id) != 1L || !cluster_id %in% names(cohort)) {
    stop("mm_folds(): `cluster_id` must name one column of the cohort. ",
         "Folds are assigned by unit, so two rows of one unit cannot be ",
         "split between training and testing.", call. = FALSE)
  }
  ids <- as.character(cohort[[cluster_id]])
  if (anyNA(ids)) {
    stop("mm_folds(): ", sum(is.na(ids)), " row(s) have no ", cluster_id,
         ", so they cannot be assigned to a unit.", call. = FALSE)
  }
  units <- unique(ids)
  if (!is.numeric(k) || length(k) != 1L || is.na(k) || k != round(k) ||
      k < 2L || k > length(units)) {
    stop("mm_folds(): `k` must be a whole number from 2 to the ",
         length(units), " unit(s) of ", cluster_id, ".", call. = FALSE)
  }
  by_unit <- stats::setNames(sample(rep_len(seq_len(k), length(units))),
                             units)
  folds <- unname(by_unit[ids])
  mm_check_folds(folds, ids)
  folds
}

#' Refuse folds in which a cluster spans more than one fold
#'
#' @param folds Fold per row.
#' @param cluster Cluster id per row.
#' @return `TRUE`, invisibly, or an error.
#' @keywords internal
mm_check_folds <- function(folds, cluster) {
  if (length(folds) != length(cluster)) {
    stop("mm_check_folds(): ", length(folds), " fold(s) for ",
         length(cluster), " cluster id(s).", call. = FALSE)
  }
  spans <- tapply(folds, as.character(cluster),
                  function(f) length(unique(f)))
  bad <- names(spans)[spans > 1L]
  if (length(bad)) {
    stop("mm_check_folds(): ", length(bad), " cluster(s) span more than one ",
         "fold (e.g. ", paste(utils::head(bad, 3), collapse = ", "), "), ",
         "so a unit is in training and test at once.", call. = FALSE)
  }
  invisible(TRUE)
}
