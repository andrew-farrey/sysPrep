# Tests for the column-resolution helpers in R/utils-columns.R ----
# These are internal functions; testthat runs tests inside the package
# namespace, so they are called directly.

test_that("resolve_col() finds column by exact name", {
  data <- tibble::tibble(hospital_name = "A", visit_id = "V1")
  result <- resolve_col(data, rlang::sym("hospital_name"))
  expect_equal(rlang::as_string(result), "hospital_name")
})

test_that("resolve_col() finds column via snake_case normalization", {
  # Data has snake_case; user supplies PascalCase equivalent
  data <- tibble::tibble(hospital_name = "A", visit_id = "V1")
  result <- resolve_col(data, rlang::sym("HospitalName"))
  expect_equal(rlang::as_string(result), "hospital_name")
})

test_that("resolve_col() aborts with informative message when column absent", {
  data <- tibble::tibble(hospital_name = "A")
  expect_error(
    resolve_col(data, rlang::sym("nonexistent_col")),
    "not found in data"
  )
})

test_that("resolve_col_optional() returns NULL when column is absent", {
  data <- tibble::tibble(hospital_name = "A")
  result <- resolve_col_optional(data, rlang::sym("nonexistent_col"))
  expect_null(result)
})

test_that("resolve_col_optional() returns symbol when column is present", {
  data <- tibble::tibble(hospital_name = "A", visit_id = "V1")
  result <- resolve_col_optional(data, rlang::sym("hospital_name"))
  expect_equal(rlang::as_string(result), "hospital_name")
})

test_that("resolve_facility_col() prefers Hospital over HospitalName when facility_col is missing and Hospital is present", {
  data <- tibble::tibble(HospitalName = "A", Hospital = 1001L, Visit_ID = "V1")
  result <- resolve_facility_col(
    data,
    rlang::sym("HospitalName"),
    facility_col_missing = TRUE
  )
  expect_equal(rlang::as_string(result), "Hospital")
})

test_that("resolve_facility_col() falls back to HospitalName when Hospital is absent", {
  data <- tibble::tibble(HospitalName = "A", Visit_ID = "V1")
  result <- resolve_facility_col(
    data,
    rlang::sym("HospitalName"),
    facility_col_missing = TRUE
  )
  expect_equal(rlang::as_string(result), "HospitalName")
})

test_that("resolve_facility_col() honors an explicitly supplied facility_col even when Hospital is present", {
  data <- tibble::tibble(HospitalName = "A", Hospital = 1001L, Visit_ID = "V1")
  result <- resolve_facility_col(
    data,
    rlang::sym("HospitalName"),
    facility_col_missing = FALSE
  )
  expect_equal(rlang::as_string(result), "HospitalName")
})

test_that("resolve_facility_col_str() returns a string, preferring Hospital when missing", {
  data <- tibble::tibble(HospitalName = "A", Hospital = 1001L, Visit_ID = "V1")
  result <- resolve_facility_col_str(
    data,
    rlang::sym("HospitalName"),
    facility_col_missing = TRUE
  )
  expect_identical(result, "Hospital")
})

test_that("restore_input_names() renames normalized columns back and leaves added columns", {
  original <- c("Hospital Name", "Visit_ID")
  cleaned <- c("hospital_name", "visit_id")
  result <- restore_input_names(
    tibble::tibble(hospital_name = "A", visit_id = "V1", .episode_id = "x"),
    input_name_map(original, cleaned)
  )
  expect_identical(names(result), c("Hospital Name", "Visit_ID", ".episode_id"))
})

test_that("finish_names() normalizes with clean_names = TRUE and restores with FALSE", {
  map <- input_name_map(c("Visit_ID"), c("visit_id"))
  expect_identical(
    names(finish_names(tibble::tibble(Visit_ID = 1), TRUE, map)),
    "visit_id"
  )
  expect_identical(
    names(finish_names(tibble::tibble(visit_id = 1), FALSE, map)),
    "Visit_ID"
  )
})

test_that("capture_col_sym() returns NULL, a symbol, or aborts on anything else", {
  f <- function(col = NULL) capture_col_sym(rlang::enquo(col))
  expect_null(f())
  expect_null(f(NULL))
  expect_identical(f(Hospital), rlang::sym("Hospital"))
  expect_identical(f("Hospital"), rlang::sym("Hospital"))
  expect_error(f(c(a, b)), "must be an unquoted column name")
})

test_that("dedupe() and summarize_duplicates() abort clearly on a non-name facility_col", {
  expect_error(
    dedupe(essence_raw, facility_col = c(a, b)),
    "unquoted column name"
  )
  expect_error(
    summarize_duplicates(essence_raw, facility_col = Hospital + 1),
    "unquoted column name"
  )
})

test_that("clean_input_names() gives the exactly named column the plain name", {
  x <- data.frame(VisitID = "A", visit_id = "X")
  expect_identical(
    names(clean_input_names(x, "visit_id")),
    c("visit_id_2", "visit_id")
  )
  expect_identical(
    names(clean_input_names(x, "VisitID")),
    c("visit_id", "visit_id_2")
  )
  expect_error(clean_input_names(x, "Visit_ID"), "more than one column")
})

test_that("dedupe() uses the exactly named visit column", {
  x <- data.frame(Hospital = "1", VisitID = c("A", "B"), visit_id = "X")
  expect_identical(
    nrow(dedupe(x, visit_col = visit_id, verbose = FALSE)),
    1L
  )
  expect_error(dedupe(x, verbose = FALSE), "more than one column")
})

lookalike_pulls <- function() {
  ed <- data.frame(
    Hospital = "1",
    Visit_ID = "A",
    c_death = "No",
    C_Death = "Yes",
    DispositionCategory = "DISCHARGED",
    HasBeenE = 1,
    HasBeenAdmitted = 0,
    C_Visit_Date_Time = "2026-01-01 01:00:00"
  )
  inp <- transform(ed, Visit_ID = "Z", HasBeenE = 0, HasBeenAdmitted = 1)
  list(ed = ed, inp = inp)
}

test_that("link_encounters() reads C_Death, not a look-alike column", {
  pulls <- lookalike_pulls()
  out <- link_encounters(pulls$ed, pulls$inp, verbose = FALSE)
  expect_identical(out$disposition_category, c("DECEASED", "DECEASED"))
  names(pulls$ed)[4] <- "CDeath"
  names(pulls$ed)[3] <- "c death"
  expect_error(
    link_encounters(pulls$ed, pulls$inp, verbose = FALSE),
    "C_Death"
  )
})

test_that("link_encounters() rejects a missing HasBeenE in the inpatient pull", {
  pulls <- lookalike_pulls()
  pulls$inp$HasBeenE <- NA
  expect_error(
    link_encounters(pulls$ed, pulls$inp, verbose = FALSE),
    "must be 0 or 1"
  )
})

biosense_pull <- function() {
  data.frame(
    Hospital = "1",
    Visit_ID = "V1",
    c_bio_sense_id = c("A", "B"),
    c_biosense_id = "X",
    Date = "2026-01-01",
    C_Unique_Patient_ID = "P"
  )
}

test_that("classify_duplicates() requires biosense_col when two spellings exist", {
  x <- biosense_pull()
  expect_error(
    classify_duplicates(x, verbose = FALSE),
    "biosense_col = c_bio_sense_id",
    fixed = TRUE
  )
  ids <- function(col) {
    classify_duplicates(
      x,
      biosense_col = {{ col }},
      return_format = "tibble",
      verbose = FALSE
    )$n_biosense_ids
  }
  expect_identical(ids(c_bio_sense_id), 2L)
  expect_identical(ids(c_biosense_id), 1L)
  names(x)[3] <- "C_BioSense_ID"
  expect_error(classify_duplicates(x, verbose = FALSE), "biosense_col")
  expect_identical(ids(C_BioSense_ID), 2L)
})

test_that("only the facility column in use is checked for look-alikes", {
  x <- data.frame(
    Hospital = "1",
    hospitalName = "A",
    hospital_name = "B",
    Visit_ID = c("V1", "V2")
  )
  expect_identical(nrow(dedupe(x, verbose = FALSE)), 2L)
  expect_error(
    dedupe(x, facility_col = HospitalName, verbose = FALSE),
    "more than one column"
  )
})

test_that("two arguments cannot name different look-alike columns", {
  x <- data.frame(Hospital = "1", VisitID = 2:1, visit_id = "X")
  expect_error(
    dedupe(x, visit_col = visit_id, order_by = VisitID, verbose = FALSE),
    "different columns"
  )
})

test_that("a dot-prefixed column never takes a real column's name", {
  x <- data.frame(C_Death = "Yes", .c_death = "No", check.names = FALSE)
  expect_identical(names(clean_names_safe(x)), c("c_death", ".c_death"))
  expect_identical(
    names(clean_input_names(x, "C_Death")),
    c("c_death", ".c_death")
  )
})

test_that("a generated suffix never takes an exactly named column's name", {
  x <- data.frame(
    Hospital = "1",
    VisitID = "X",
    visit_id = "Y",
    visit_id_2 = c("A", "B"),
    visit_id_2_2 = "Z"
  )
  for (data in list(x, x[5:1])) {
    out <- dedupe(data, visit_col = visit_id_2, verbose = FALSE)
    expect_setequal(out$visit_id_2, c("A", "B"))
  }
})

test_that("link_encounters() applies a merge override to the column named", {
  ed <- data.frame(
    Hospital = "1",
    Visit_ID = "A",
    HasBeenE = 1,
    HasBeenAdmitted = 0,
    C_Visit_Date_Time = "2026-01-01 01:00:00",
    custom_score = "a",
    Custom_Score = "b"
  )
  inp <- transform(
    ed,
    HasBeenE = 0,
    HasBeenAdmitted = 1,
    custom_score = "c",
    Custom_Score = "d"
  )
  link <- function(ed, inp, fields, clean = FALSE) {
    link_encounters(
      ed,
      inp,
      merge_fields = fields,
      clean_names = clean,
      verbose = FALSE
    )
  }
  override <- c(Custom_Score = "prefer_primary")
  for (data in list(list(ed, inp), list(ed[7:1], inp), list(ed, inp[7:1]))) {
    out <- link(data[[1]], data[[2]], override)
    expect_identical(out$Custom_Score, "b")
    expect_identical(out$custom_score, "a; c")
    cleaned <- link(data[[1]], data[[2]], override, clean = TRUE)
    expect_identical(cleaned$custom_score, "b")
    expect_identical(cleaned$custom_score_2, "a; c")
  }
  expect_error(
    link(ed, inp, c(CustomScore = "prefer_primary")),
    "more than one column"
  )
})
