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
  death <- resolve_col_str(data, rlang::ensym(death_col))
  category <- resolve_col_str(data, rlang::ensym(category_col))
  discharge <- resolve_col_str(data, rlang::ensym(discharge_col))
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
