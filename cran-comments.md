## Version 0.2.2 (GitHub release only)

Version 0.2.2 is a patch release on GitHub (see `NEWS.md`). It is not submitted
to CRAN, and it does not replace the 0.2.1 submission below. Checks on the
0.2.2 sources, local Windows 11, R 4.6.1 (ucrt), x86_64-w64-mingw32:

* `R CMD check --as-cran` (`devtools::check(cran = TRUE)`): 0 errors,
  0 warnings, 0 notes. The new-submission NOTE listed below did not appear in
  this local run, which does not reach CRAN's incoming feasibility check.
* 429 test blocks (1,299 expectations), 0 failures; 100% line coverage
  (`covr::package_coverage()`).
* `spelling::spell_check_package()`: no errors. `urlchecker::url_check()`: all
  28 URLs correct.
* `air format --check .`, `jarl check .`, and `lintr::lint_package()` report
  nothing.
* win-builder, R 4.6.2 (release), Windows Server 2022: 0 errors, 0 warnings,
  1 NOTE (new submission, with the NSSP/Syndromic spelling words explained
  below). Examples, tests, and the vignette rebuild passed.
* R-hub (`rhub.yaml`, run on the 0.2.2 sources): linux, windows, macos-arm64,
  ubuntu-release, ubuntu-next, ubuntu-clang, gcc16, atlas, nold, m1-san, and
  vnu all passed. The `macos` (R-devel, Intel) job failed in all three
  attempts before sysPrep was installed: the runner setup step could not
  install `qpdf` through Homebrew ("Failed to install qpdf ... brew failed
  with exit code 1"). This is a runner problem, not a package failure, and
  R-devel was checked on the other platforms above.
* GitHub Actions on the 0.2.2 commit: R-CMD-check, test-coverage, lint, and
  pkgdown (including articles) all passed.

## Submission

This is a new submission of sysPrep 0.2.1 (the package is not yet on CRAN).
Version 0.1.0 was released only on GitHub and archived on Zenodo
(<https://doi.org/10.5281/zenodo.23603551>). Version 0.2.0 was tagged on GitHub
but never released or submitted; 0.2.1 supersedes it. Both follow a substantial
refactoring and independent review of 0.1.0 (see `NEWS.md`).

## R CMD check results

0 errors | 0 warnings | 1 note

* This is a new submission (the only NOTE, from "checking CRAN incoming
  feasibility").
* win-builder has in earlier runs also listed "Possibly misspelled words in
  DESCRIPTION: NSSP, Syndromic, syndromic". These are correct: NSSP is the
  National Syndromic Surveillance Program (a proper-noun program name) and
  "syndromic" is a standard epidemiological term, not a typo.

## Test environments

* local Windows 11, R 4.6.1 (ucrt), x86_64-w64-mingw32:
  `R CMD check --as-cran` on the 0.2.1 sources, 0 errors, 0 warnings,
  1 NOTE (new submission); 420 test blocks (1,273 expectations), 100% line
  coverage
* GitHub Actions (`.github/workflows/R-CMD-check.yaml`, every push):
  ubuntu-latest (release, devel, oldrel-1), macOS-latest (release),
  windows-latest (release); green on `31765d1`
* win-builder (R-release, R 4.6.2 (2026-10-29 ucrt), Windows Server 2022):
  checked 2026-12-01 on 0.2.1 (`31765d1`), 1 NOTE (new submission; the spelling false
  positives described above); examples, tests, vignettes and both manuals
  OK (<https://win-builder.r-project.org/pz4HxFl04D5B/>)
* R-hub (`rhub::rhub_check()`, `.github/workflows/rhub.yaml`), 12 platforms
  (linux, windows, macos, macos-arm64, ubuntu-release, ubuntu-next,
  ubuntu-clang, gcc16, atlas, nold, m1-san, vnu): all 12 passed on 0.2.1
  (run of 2026-11-30 on commit `31765d1`, which adds the copyright holders;
  the earlier 2026-11-18 run on the version-bump commit also passed all 12).
  The R-hub `nosuggests` platform (a container with none of the `Suggests`
  packages installed) is deliberately not run: it fails every time at
  "re-building of vignette outputs" ("there is no package called
  'rmarkdown'"), because the vignette builder (`knitr`, `rmarkdown`) is in
  `Suggests` as usual for a package with vignettes. In earlier runs on
  0.1.0.9000 (2026-10-27, 2026-10-30, 2026-11-05) that was its only failure;
  examples and tests passed with no `Suggests` installed.

## Downstream dependencies

None (new package).

## Notes for CRAN reviewers

This package formalizes preprocessing methods developed through applied
syndromic surveillance research using the NSSP ESSENCE API. All example
data are fully synthetic with no real patient, facility, or geographic
identifiers. The package does not connect to any external API directly;
it operates on data frames returned by the ESSENCE API (accessible via
the separate `Rnssp` package). The package is designed for ESSENCE
`dataDetails` pulls from the `va_er` (Patient Location, Full Details) and
`va_hosp` (Facility Location, Full Details) data sources, which it was
developed and tested against.

`link_encounters()` is documented as experimental: it is in active use for
state surveillance, and the rules that reconcile the two records of one
encounter are still being refined against real ESSENCE pulls. Its help page
lists which fields a production pipeline already pulls and links, which were
exercised on real pulls only in exploratory work, and which are tested on
synthetic data only; no formal validation is claimed. The rule for each
field is taken from the NSSP ESSENCE data dictionary and kept in
`data-raw/merge_field_classification.csv` (not part of the built package),
from which the internal table `R/sysdata.rda` is generated by
`data-raw/merge_field_table.R`.

`Authors@R` lists the U.S. Centers for Disease Control and Prevention as
funder (`role = "fnd"`); the funding statement is also in the README and in
`?sysPrep`.

Copyright is held by the author and by the University of Kentucky (`cph` in
`Authors@R`, both named in `LICENSE`). `inst/COPYRIGHTS`, referenced by the
`Copyright` field, states the split: the author holds the work through version
0.1.0, and the University of Kentucky holds all subsequent work. Both license
the package under MIT.
