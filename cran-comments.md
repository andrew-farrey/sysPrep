## Submission

This is an update from 0.2.1 to 0.2.3. It follows 0.2.1 (published
2026-12-29) closely to correct errors in how deaths were recorded. In 0.2.1,
`link_encounters()` applied its death rule only to records that had more than
one patient-class row. An emergency department visit flagged as a death
(`C_Death = "Yes"`) with no linked counterpart kept a non-death disposition.
Separately, a look-alike column (for example `c_death` beside `C_Death`) could
be read in place of the intended one. Either can lead to deaths being
undercounted. We would rather correct this now, while few users depend on
0.2.1.

The update also adds `reconcile_fatal_dispositions()`, which applies the same
rule to individual visits, and fixes other edge cases (see `NEWS.md`). Some
input that was previously accepted is now an error: a `merge_fields` name that
matches no merged column, two columns that clean to the same required name with
neither named exactly, more than one spelling of the record ID in
`classify_duplicates()` without its new `biosense_col` argument, and a missing
or non-0/1 `HasBeenE` in the inpatient pull. Version 0.2.2 was a GitHub release
only.

No published references describe the methods, so none were added to
`Description`.

## R CMD check results

0 errors | 0 warnings | 1 note

* "Days since last update": see above.
* Words that may be flagged as misspelled in DESCRIPTION (NSSP, Syndromic,
  syndromic) are correct: NSSP is the National Syndromic Surveillance Program,
  and "syndromic" is a standard epidemiological term.

## Test environments

* local Windows 11, R 4.6.1 (ucrt): `R CMD check --as-cran`, 0 errors,
  0 warnings, 1 note; 450 test blocks (1,410 expectations), 100% line
  coverage.
* win-builder, R 4.6.2 (release), Windows Server 2022 (2026-12-30): 1 NOTE
  ("Days since last update").
* R-hub: linux, windows, macos-arm64, ubuntu-release, ubuntu-next,
  ubuntu-clang, gcc16, atlas, nold, m1-san, and vnu all passed (2026-12-30).
* GitHub Actions: ubuntu (release, devel, oldrel-1), macOS (release), and
  Windows (release) passed.

## Downstream dependencies

None.

## Notes for CRAN reviewers

All example data are fully synthetic. The package does not connect to any
external service. `link_encounters()` is documented as experimental, and no
formal validation of the methods is claimed.
