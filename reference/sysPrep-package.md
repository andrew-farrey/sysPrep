# sysPrep: Preprocessing Methods for NSSP ESSENCE Syndromic Surveillance Data

Provides a suite of functions for preprocessing and quality assurance of
syndromic surveillance data obtained from the National Syndromic
Surveillance Program (NSSP) Electronic Surveillance System for the Early
Notification of Community-based Epidemics (ESSENCE) API. Functions
address common data quality challenges including visit-level
deduplication with mechanism classification, care setting filtering with
facility type correction, emergency department to inpatient encounter
linkage for improved burden estimation, and geographic attribution for
out-of-state and non-residential visits. Methods were developed through
applied drug overdose surveillance and cluster detection. Designed for
ESSENCE 'dataDetails' pulls from the 'va_er' (Patient Location, Full
Details) and 'va_hosp' (Facility Location, Full Details) data sources,
which it was developed and tested against.

## Funding

`sysPrep` began as independent work by its author. Development since
September 2026 has been carried out in part under Kentucky AVERT.

Development of `sysPrep` since September 2026 was supported in part by
the Centers for Disease Control and Prevention (CDC) of the U.S.
Department of Health and Human Services (HHS) as part of Cooperative
Agreement Number 5 NU17CE010182-03-00 totaling \$550,000 with 0%
financed with nongovernmental sources. The contents are those of the
author and do not necessarily represent the official views of, nor an
endorsement by, CDC, HHS, or the U.S. government. For more information,
please visit CDC.gov.

## Package Options

`options(sysPrep.quiet = TRUE)` suppresses the startup message shown on
[`library(sysPrep)`](https://github.com/andrew-farrey/sysPrep). Set it
in your `.Rprofile` to disable it permanently, or wrap a single call in
[`suppressPackageStartupMessages()`](https://rdrr.io/r/base/message.html)
to suppress it just once.

## See also

Useful links:

- <https://github.com/andrew-farrey/sysPrep>

- <https://andrew-farrey.github.io/sysPrep/>

- Report bugs at <https://github.com/andrew-farrey/sysPrep/issues>

## Author

**Maintainer**: Andrew Farrey <afarrey11@outlook.com>
([ORCID](https://orcid.org/0000-0003-4279-0998)) \[copyright holder\]

Authors:

- Andrew Farrey <afarrey11@outlook.com>
  ([ORCID](https://orcid.org/0000-0003-4279-0998)) \[copyright holder\]

Other contributors:

- University of Kentucky (Copyright in work after version 0.1.0; see
  inst/COPYRIGHTS) \[copyright holder\]

- Centers for Disease Control and Prevention (Supported development
  since September 2026 in part; Cooperative Agreement 5
  NU17CE010182-03-00) \[funder\]
