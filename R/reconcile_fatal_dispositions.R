#' Reconcile fatal discharge dispositions for individual visits
#'
#' A facility may report a death after recording a working disposition.
#' When `C_Death` is affirmative (Yes, 1 or TRUE, ignoring case and surrounding
#' whitespace), the category is `DECEASED`, or the discharge value matches
#' the NSSP fatal mapping, set the death flag to affirmative,
#' set the category to `DECEASED` and replace missing or nonfatal
#' discharge dispositions with `DECEASED`. Keep existing NSSP fatal codes
#' (20, 22 through 29, 40 through 42) and fatal labels such as `Expired`.
#' This avoids assigning a specific discharge code without source evidence.
#'
#' Each row is evaluated independently. A corrected `C_Death` is `"Yes"`
#' for text, `1` for a numeric flag, `"1"` for text coded 0/1, or `TRUE`
#' for a logical flag. Rows without evidence of death are left alone.
#' Corrected fields become character if needed. Raw ESSENCE names
#' (including `Discharge_Disposition`) and snake_case names are accepted.
#' A column named exactly as in `data` is always the one used. If no name
#' matches exactly and more than one matches after cleaning (for example
#' `DischargeDisposition` beside `Discharge_Disposition` when you ask for
#' `discharge_disposition`), the function aborts.
#'
#' All three columns are required. ESSENCE reports `C_Death` as a character
#' field containing `"Yes"` or `"No"`; numeric and character 0/1 indicators
#' and logical values are also accepted for previously transformed data.
#' The rule reconciles evidence recorded in ESSENCE. It has not been
#' validated against mortality records.
#'
#' @param data A data frame of visits.
#' @param death_col,category_col,discharge_col Bare or quoted column names for
#'   the death indicator, disposition category and discharge disposition.
#' @param clean_names Use snake_case output names. Set to FALSE to retain
#'   the input names.
#' @param verbose Report the number of visits with corrected dispositions.
#' @return The input rows in their original order with reconciled dispositions.
#' @seealso [link_encounters()]
#' @examples
#' visits <- data.frame(
#'   C_Death = c("Yes", "No", "No"),
#'   DispositionCategory = c("ADMIT", "DECEASED", "DISCHARGED"),
#'   DischargeDisposition = c("Home", "20", "Home")
#' )
#' reconcile_fatal_dispositions(visits)
#' @export
reconcile_fatal_dispositions <- function(
  data,
  death_col = "C_Death",
  category_col = "DispositionCategory",
  discharge_col = "DischargeDisposition",
  clean_names = TRUE,
  verbose = TRUE
) {
  check_data_frame(data)
  check_flag(clean_names)
  check_flag(verbose)
  original <- names(data)
  data <- clean_names_safe(data)
  name_map <- input_name_map(original, names(data))
  # Columns are located by the input's own names, before cleaning can rename
  # one of two look-alike columns ----
  death <- names(data)[input_col_position(original, rlang::ensym(death_col))]
  category <- names(data)[
    input_col_position(original, rlang::ensym(category_col))
  ]
  discharge <- names(data)[
    input_col_position(original, rlang::ensym(discharge_col))
  ]
  if (anyDuplicated(c(death, category, discharge)) > 0L) {
    cli::cli_abort("The death and disposition columns must be distinct.")
  }
  flagged <- affirmative_death(data[[death]])
  fatal <- fatal_discharge(data[[discharge]])
  died <- flagged | fatal | disposition_severity(data[[category]]) == 2L
  fix_category <- died & !data[[category]] %in% "DECEASED"
  fix_discharge <- died & !fatal
  data[[death]] <- set_death_flag(data[[death]], died)
  data[[category]] <- set_deceased(data[[category]], fix_category)
  data[[discharge]] <- set_deceased(data[[discharge]], fix_discharge)
  if (verbose) {
    count <- sum((died & !flagged) | fix_category | fix_discharge)
    cli::cli_inform(paste("Visits with corrected fatal dispositions:", count))
  }
  finish_names(data, clean_names, name_map)
}

# The position of a column argument among the input's original names: an exact
# match first, otherwise each name cleaned on its own, so that janitor's
# suffixing of duplicates cannot hide an ambiguity
input_col_position <- function(original, col_sym, call = rlang::caller_env()) {
  col <- rlang::as_string(col_sym)
  hit <- which(original == col)
  if (length(hit) == 0L) {
    cleaned <- vapply(
      original,
      janitor::make_clean_names,
      character(1),
      USE.NAMES = FALSE
    )
    hit <- which(
      cleaned == janitor::make_clean_names(col) & !startsWith(original, ".")
    )
  }
  if (length(hit) == 0L) {
    cli::cli_abort("Column {.val {col}} not found in data.", call = call)
  }
  if (length(hit) > 1L) {
    cli::cli_abort(
      c(
        "{.val {col}} matches more than one column: {.val {original[hit]}}.",
        "i" = "Name the column exactly as it appears in the data."
      ),
      call = call
    )
  }
  hit
}

affirmative_death <- function(x) {
  tolower(trimws(as.character(x))) %in% c("yes", "1", "true")
}

fatal_discharge <- function(x) {
  value <- toupper(stringr::str_squish(as.character(x)))
  value %in%
    c(
      "20",
      as.character(22:29),
      as.character(40:42),
      "DECEASED",
      "DIED - EXPIRED",
      "DISCHARGE TO MORGUE",
      "DISCHARGED -EXPIRED",
      "E",
      "EXP",
      "EXPIRATION",
      "EXPIRED",
      "EXPIRED ARREST",
      "EXPIRED DECEASED ON ARRIVAL",
      "EXPIRED DOA",
      "EXPIRED IN ED",
      "EXPIRED IN ER",
      "EXPIRED."
    )
}

set_deceased <- function(x, change) {
  if (any(change)) {
    x <- as.character(x)
    x[change] <- "DECEASED"
  }
  x
}
