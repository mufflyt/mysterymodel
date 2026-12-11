# Assign cross-validation folds by cluster, never by row

Every row of one cluster (an applicant, a patient) goes to the same
fold, so no unit is trained on and tested on at once. `cluster_id` is
required: to fold by row, name a column that is unique per row, which
makes the assumption visible.

## Usage

``` r
mm_folds(cohort, k, cluster_id)
```

## Arguments

- cohort:

  Rows to fold.

- k:

  Number of folds.

- cluster_id:

  Column naming the unit.

## Value

An integer fold, one per row.
