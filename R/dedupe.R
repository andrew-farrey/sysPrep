# dedupe() ----
#' Remove duplicate records from an ESSENCE data pull
#'
#' Retains one row per unique facility x visit identifier combination.
#' ESSENCE data frequently contains multiple rows for the same visit due to
#' query overlap, multi-facility pulls, or late-arriving record updates.
#' This function formalizes the deduplication step prior to case counting,
#' cluster detection, or geographic attribution.
#'
#' @details
#' ## Why deduplication is necessary
#' The ESSENCE API may return multiple rows for a single facility x Visit_ID
#' combination due to several mechanisms: standard data feed retransmissions,
#' midnight-crossing visits that trigger recomputation of C_BioSense_ID,
#' patient identifier corrections mid-visit, and patient class transitions.
#' Without deduplication, visit counts, rates, and cluster detection outputs
#' are inflated. See [classify_duplicates()] to understand the mechanism of
#' duplication in a specific pull before deduplicating.
#'
#' ## Deduplication key
#' The deduplication key is always `facility_col x visit_col`. Visit_ID is
#' unique within a facility in ESSENCE; the same Visit_ID at two different
#' facilities represents two distinct encounters and is not collapsed.
#'
#' ## Missing key values are never treated as duplicates
#' A row with a missing `facility_col` or `visit_col` value has an unknown
#' identity, not one confirmed to match every other row with a missing
#' value. `dedupe()` never groups two such rows together, even when they
#' share the same facility and both have a missing `visit_col`: each is
#' retained as its own distinct row. This differs from grouping directly
#' on the raw columns (e.g. `dplyr::group_by()`), which follows SQL's
#' `GROUP BY` convention of treating every `NA` as equal to every other
#' `NA` and would otherwise silently discard genuinely distinct visits
#' whose identifier happened to be missing. `rlang::inform()` reports how
#' many rows were affected whenever this occurs.
#'
#' ## Facility identifier preference
#' When `facility_col` is not explicitly supplied, `dedupe()` prefers
#' `Hospital`/`C_BioSense_Facility_ID` (a stable numeric facility
#' identifier) over `HospitalName` whenever it's present in the data,
#' falling back to `HospitalName` only if `Hospital` isn't available. A
#' facility rename or rebrand changes `HospitalName` but not `Hospital`;
#' deduplicating by name can silently split what should be one facility's
#' rows across a rename, or merge two different facilities that briefly
#' share a display name. Explicitly passing `facility_col` (either
#' column) always overrides this preference exactly as given.
#'
#' ## keep strategies
#' \describe{
#'   \item{`"first"` (default)}{Retains the first row as received. When
#'     `order_by` is supplied, retains the earliest record by that column.
#'     Fastest and most transparent.}
#'   \item{`"last"`}{Retains the final row. When `order_by` is supplied,
#'     retains the most recently received record; appropriate when ESSENCE
#'     records are updated chronologically and later rows reflect corrected
#'     information. Use `Arrived_Date_Time` as `order_by` to retain the most
#'     recently transmitted version of each record. A row with a missing
#'     `order_by` value sorts after every row that has one, so `"last"`
#'     retains it over the rows with a value; make sure `order_by` is
#'     populated, or filter such rows first.}
#'   \item{`"most_complete"`}{Retains the row with the fewest `NA` values
#'     across all columns. Useful when records vary in completeness due to
#'     late-arriving lab or disposition fields. `order_by` is ignored and a
#'     warning is issued if supplied.}
#' }
#'
#' ## Column name flexibility
#' All `_col` arguments accept both raw ESSENCE column names (e.g.,
#' `HospitalName`) and post-[janitor::clean_names()] equivalents (e.g.,
#' `hospital_name`). The function normalizes both the supplied name and the
#' data's column names to snake_case for matching, then returns results using
#' the actual column names present in the data.
#'
#' @param data A data frame of raw ESSENCE visit-level records.
#' @param facility_col Unquoted
#'   column name identifying the facility. When not supplied, prefers
#'   `Hospital`/`C_BioSense_Facility_ID` over `HospitalName` if present;
#'   see the "Facility identifier preference" section of [dedupe()].
#'   Accepts both raw ESSENCE names and post-[janitor::clean_names()]
#'   equivalents.
#' @param visit_col Unquoted
#'   column name identifying the visit. Defaults to `Visit_ID`. Use another
#'   column only if it identifies a single visit within a facility (for
#'   example a site-specific visit or encounter number). Do not use a
#'   patient-level identifier such as `C_Unique_Patient_ID`, an MRN, or
#'   `MedicalRecordNumber`: those are shared by all of a patient's visits, so
#'   every repeat visit by the same patient would be collapsed into one row.
#'   An identifier has no numeric meaning: values are compared as text (the
#'   number `100000` and the text `"100000"` are the same visit), and the
#'   column is returned in the type it arrived in. Accepts both raw ESSENCE
#'   names and post-[janitor::clean_names()] equivalents.
#' @param order_by Optional.
#'   Unquoted column name to sort by within each facility x visit group
#'   before applying `keep`. Ignored when `keep = "most_complete"` (a warning
#'   is issued). Use `Arrived_Date_Time` to retain the most recently
#'   transmitted record (`keep = "last"`) or the earliest (`keep = "first"`).
#'   Other useful options: `C_Visit_Date`, `C_Visit_Date_Time`, `Date`.
#'   Defaults to `NULL` (row order as received).
#' @param keep Character string. Which row to retain per group. One of
#'   `"first"` (the default, when `keep` is not supplied), `"last"`, or
#'   `"most_complete"`. See Details.
#' @param clean_names Logical. If `TRUE` (default), applies
#'   [janitor::clean_names()] to standardize column names to snake_case on
#'   output. If `FALSE`, the input's own column names are restored on output
#'   (every function normalizes names internally so that column arguments
#'   resolve either way); any columns the function itself adds keep their
#'   snake_case or dot-prefixed names.
#' @param verbose Logical. If `FALSE`, suppresses informational messages
#'   (`rlang::inform()`); warnings and errors are always shown regardless.
#'   Defaults to `TRUE`.
#' @return A deduplicated data frame with one row per `facility_col` x
#'   `visit_col` combination.
#'
#' @examples
#' # Default: one row per Hospital x Visit_ID (Hospital is preferred over
#' # HospitalName since essence_raw has it), first row as received
#' essence_raw |> dedupe()
#'
#' # Retain earliest record by visit date
#' essence_raw |> dedupe(order_by = Date, keep = "first")
#'
#' # Retain most recently transmitted record (best for rolling pulls)
#' essence_raw |> dedupe(order_by = Arrived_Date_Time, keep = "last")
#'
#' # Retain most complete record per visit
#' essence_raw |> dedupe(keep = "most_complete")
#'
#' # Use numeric facility ID instead of name
#' essence_raw |> dedupe(facility_col = Hospital)
#'
#' # Works with post-clean_names() column names too
#' essence_raw |>
#'   janitor::clean_names() |>
#'   dedupe(order_by = arrived_date_time, keep = "last")
#'
#' # Full recommended pre-processing pipeline
#' essence_raw |>
#'   dedupe(order_by = Arrived_Date_Time, keep = "last") |>
#'   filter_care_setting() |>
#'   assign_treating_geography()
#'
#' @seealso [summarize_duplicates()] to count duplicates before deduplication;
#'   [classify_duplicates()] to understand duplication mechanisms.
#' @export
dedupe <- function(
  data,
  facility_col = NULL,
  visit_col = Visit_ID,
  order_by = NULL,
  keep = c("first", "last", "most_complete"),
  clean_names = TRUE,
  verbose = TRUE
) {
  check_data_frame(data)
  check_flag(clean_names)
  check_flag(verbose)

  # facility_col defaults to NULL (rather than a fixed column) so the
  # printed signature/Usage line doesn't misrepresent the smart default
  # below as a plain HospitalName default ----
  facility_col_sym <- capture_col_sym(rlang::enquo(facility_col))
  facility_col_missing <- is.null(facility_col_sym)

  keep <- rlang::arg_match(keep)

  # Normalize names upfront ----
  original_names <- names(data)
  order_quo <- rlang::enquo(order_by)
  data <- clean_input_names(
    data,
    c(
      facility_names(facility_col_sym, names(data)),
      rlang::as_string(rlang::ensym(visit_col)),
      as_string_or_null(capture_col_sym(order_quo, "order_by"))
    )
  )
  facility_col <- resolve_facility_col(
    data,
    facility_col_sym,
    facility_col_missing
  )
  visit_col <- resolve_col(data, rlang::ensym(visit_col))

  # Apply the optional order_by, then keep one row per facility x visit
  # group according to `keep` ----
  data <- sort_for_dedupe(
    data,
    facility_col,
    visit_col,
    order_quo,
    keep
  )

  deduped <- keep_group_rows(
    data,
    rlang::as_string(facility_col),
    rlang::as_string(visit_col),
    keep,
    verbose
  )

  if (clean_names) {
    clean_names_safe(deduped)
  } else {
    stats::setNames(deduped, original_names)
  }
}
