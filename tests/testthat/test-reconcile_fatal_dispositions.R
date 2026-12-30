test_that("NSSP fatal codes and labels survive a stale category", {
  fatal <- c(
    "20",
    as.character(22:29),
    as.character(40:42),
    "DECEASED",
    "DIED - Expired",
    "Discharge to   Morgue",
    "Discharged   -Expired",
    "E",
    "EXP",
    "EXPIRATION",
    "EXPIRED",
    "Expired Arrest",
    "Expired DECEASED on Arrival",
    "Expired DOA",
    "Expired in ED",
    "Expired in ER",
    "Expired."
  )
  visits <- data.frame(
    C_Death = FALSE,
    DischargeDisposition = fatal,
    DispositionCategory = "ADMIT",
    Visit_ID = seq_along(fatal)
  )
  out <- reconcile_fatal_dispositions(visits, verbose = FALSE)
  expect_identical(out$discharge_disposition, fatal)
  expect_true(all(out$c_death))
  expect_true(all(out$disposition_category == "DECEASED"))
  expect_identical(out$visit_id, visits$Visit_ID)
  expect_identical(reconcile_fatal_dispositions(out, verbose = FALSE), out)
})

test_that("only complete mapped discharge values establish death across pulls", {
  ed <- tibble::tibble(
    Hospital = "H1",
    Visit_ID = c("A", "B", "C", "D"),
    HasBeenE = 1L,
    HasBeenAdmitted = 0L,
    Date = "2026-12-01",
    Time = "10:00:00",
    C_Death = "No",
    DispositionCategory = "ADMIT",
    Discharge_Disposition = "Home"
  )
  ip <- dplyr::mutate(
    ed,
    HasBeenE = 0L,
    HasBeenAdmitted = 1L,
    Discharge_Disposition = c("20", "Expired", "21", "Not expired")
  )
  for (out in list(
    reconcile_fatal_dispositions(ip, verbose = FALSE),
    link_encounters(ed, ip, verbose = FALSE)
  )) {
    expect_identical(out$c_death, c("Yes", "Yes", "No", "No"))
    expect_identical(
      out$disposition_category,
      c("DECEASED", "DECEASED", "ADMIT", "ADMIT")
    )
    expect_identical(out$discharge_disposition[1:2], c("20", "Expired"))
  }
})

test_that("the death rule works in both directions and preserves missingness", {
  visits <- data.frame(
    C_Death = factor(c(" Yes ", " 1 ", "TRUE", "No", NA, "0")),
    Discharge_Disposition = factor(c("Home", "21", NA, "Home", NA, "Home")),
    DispositionCategory = c("ADMIT", NA, "UNKNOWN", "ADMIT", NA, "DECEASED")
  )
  expect_message(
    out <- reconcile_fatal_dispositions(visits, clean_names = FALSE),
    "corrected fatal dispositions: 4"
  )
  expect_true(is.factor(out$C_Death))
  expect_equal(
    as.character(out$C_Death),
    c(" Yes ", " 1 ", "TRUE", "No", NA, "Yes")
  )
  expect_equal(
    out$Discharge_Disposition,
    c(rep("DECEASED", 3), "Home", NA, "DECEASED")
  )
  expect_equal(
    out$DispositionCategory,
    c(rep("DECEASED", 3), "ADMIT", NA, "DECEASED")
  )
})

test_that("a fatal category alone repairs the flag using its original coding", {
  inputs <- list("No", " 0 ", 0L, 0, FALSE, NA_character_)
  expected <- list("Yes", "1", 1L, 1, TRUE, "Yes")
  for (i in seq_along(inputs)) {
    x <- data.frame(
      c_death = inputs[[i]],
      disposition_category = " deceased ",
      discharge_disposition = "Home"
    )
    out <- reconcile_fatal_dispositions(x, verbose = FALSE)
    expect_identical(out$c_death, expected[[i]])
    expect_identical(out$disposition_category, "DECEASED")
    expect_identical(out$discharge_disposition, "DECEASED")
    expect_identical(reconcile_fatal_dispositions(out, verbose = FALSE), out)
  }
})

test_that("numeric codes, custom names and empty input are supported", {
  x <- data.frame(
    flag = c(1L, 1L, 0L),
    code = c(20L, 21L, 30L),
    outcome = "ADMIT"
  )
  out <- reconcile_fatal_dispositions(x, flag, outcome, code, verbose = FALSE)
  expect_identical(out$code, c("20", "DECEASED", "30"))
  expect_identical(out$flag, x$flag)
  empty <- x[0, ]
  expect_identical(
    reconcile_fatal_dispositions(empty, flag, outcome, code, verbose = FALSE),
    empty
  )
  expect_error(reconcile_fatal_dispositions(x), "C_Death")
  expect_error(reconcile_fatal_dispositions(x, flag, code, code), "distinct")
})

test_that("collapsed linkage handles factor, logical and padded flags", {
  for (flag in list(factor(c("No", "No")), c(FALSE, TRUE), c("0", " 1 "))) {
    ed <- tibble::tibble(
      Hospital = "H1",
      Visit_ID = c("A", "B"),
      HasBeenE = 1L,
      HasBeenAdmitted = 0L,
      C_Death = flag,
      DispositionCategory = c("DECEASED", "ADMIT"),
      Date = "2026-12-01",
      Time = "12:00:00"
    )
    out <- suppressMessages(link_encounters(ed, ed[0, ]))
    expect_true(affirmative_death(out$c_death[1]))
    if (is.logical(flag)) {
      expect_identical(out$c_death, c(TRUE, TRUE))
      expect_true(all(out$disposition_category == "DECEASED"))
    }
    if (is.character(flag)) {
      expect_identical(out$c_death[1], "1")
    }
  }
})

test_that("fatal linkage uses source codes and long output preserves disagreements", {
  visit <- function(ed, code) {
    tibble::tibble(
      Hospital = "H1",
      Visit_ID = c("A", "B", "C", "D"),
      HasBeenE = as.integer(ed),
      HasBeenAdmitted = as.integer(!ed),
      Date = "2026-12-01",
      Time = "12:00:00",
      C_Death = !ed,
      DispositionCategory = "ADMIT",
      DischargeDisposition = code
    )
  }
  ed <- visit(TRUE, c("Home", "20", "Expired", "Home"))
  ip <- visit(FALSE, c("Admitted", "ADMIT", "42", NA))
  out <- link_encounters(ed, ip, verbose = FALSE)
  expect_identical(
    out$discharge_disposition,
    c("DECEASED", "20", "42", "DECEASED")
  )
  expect_true(all(out$disposition_category == "DECEASED"))
  expect_true(all(out$c_death))
  raw <- link_encounters(ed, ip, return_format = "long", verbose = FALSE)
  expect_true(all(raw$disposition_category == "ADMIT"))
  expect_equal(sum(raw$c_death), 4L)
  expect_setequal(
    raw$discharge_disposition,
    c(ed$DischargeDisposition, ip$DischargeDisposition)
  )
})

test_that("an exactly named column is used when two names clean to the same name", {
  visits <- data.frame(
    C_Death = "No",
    DispositionCategory = "ADMIT",
    DischargeDisposition = "20",
    Discharge_Disposition = "Home"
  )
  for (data in list(visits, visits[c(1, 2, 4, 3)])) {
    for (clean in c(TRUE, FALSE)) {
      home <- reconcile_fatal_dispositions(
        data,
        discharge_col = Discharge_Disposition,
        clean_names = clean,
        verbose = FALSE
      )
      expect_equal(home[[1]], "No")
      expect_equal(home[[2]], "ADMIT")
      fatal <- reconcile_fatal_dispositions(
        data,
        discharge_col = "DischargeDisposition",
        clean_names = clean,
        verbose = FALSE
      )
      expect_equal(fatal[[1]], "Yes")
      expect_equal(fatal[[2]], "DECEASED")
    }
  }
})

test_that("a column name matching two inputs only after cleaning aborts", {
  visits <- data.frame(
    C_Death = "No",
    DispositionCategory = "ADMIT",
    DischargeDisposition = "20",
    Discharge_Disposition = "Home"
  )
  expect_error(
    reconcile_fatal_dispositions(visits, discharge_col = discharge_disposition),
    "more than one column"
  )
})
