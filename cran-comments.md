## Submission

This is an update from 0.2.1 to 0.2.2. It follows 0.2.1 (published
2026-12-29) closely to correct an error in how deaths were recorded. In 0.2.1,
`link_encounters()` applied its death rule only to records that had more than
one patient-class row. An emergency department visit flagged as a death
(`C_Death = "Yes"`) with no linked counterpart kept a non-death disposition,
which can lead to deaths being undercounted. We would rather correct this now,
while few users depend on 0.2.1.

The update also adds `reconcile_fatal_dispositions()`, which applies the same
rule to individual visits, and fixes other edge cases (see `NEWS.md`). One
other change in behavior: a `merge_fields` name that matches no merged column
is now an error.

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
  0 warnings, 0 notes; 442 test blocks (1,392 expectations), 100% line
  coverage.
* win-builder, R 4.6.2 (release), Windows Server 2022 (2026-12-30): 1 NOTE
  ("Days since last update").
* R-hub: linux, windows, macos-arm64, ubuntu-release, ubuntu-next,
  ubuntu-clang, gcc16, atlas, nold, m1-san, and vnu all passed (2026-12-30).
* GitHub Actions: ubuntu (release, devel, oldrel-1), macOS (release), and
  Windows (release) passed.

The win-builder and R-hub runs used commit `956e8dc`. Later changes are to
documentation, citation metadata, and release notes only; package code and
tests are unchanged.

## Downstream dependencies

None.

## Notes for CRAN reviewers

All example data are fully synthetic. The package does not connect to any
external service. `link_encounters()` is documented as experimental, and no
formal validation of the methods is claimed.
