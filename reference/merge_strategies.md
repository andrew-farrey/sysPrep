# Merge strategies for link_encounters()

Internal helpers that reconcile one field across the rows of a multi-row
care episode when
[`link_encounters()`](https://andrew-farrey.github.io/sysPrep/reference/link_encounters.md)
collapses it to a single row.

## Usage

``` r
merge_strategies

check_merge_fields(merge_fields, call = rlang::caller_env())

merge_field_value(
  values,
  patient_classes,
  primary_value,
  strategy,
  delimiter,
  severity_row = NA_integer_,
  from_inpatient = rep(FALSE, length(values))
)

merge_concat(
  values,
  primary_value,
  informative = is_informative(values),
  primary_informative = is_informative(primary_value)
)

contains_whole(text, value)

merge_union_delimited(values, delimiter)

merge_union_ccdd(values, delimiter)

merge_prefer_yes(values, primary_value)

merge_prefer_admission(values, patient_classes, primary_value)

disposition_severity(x)

severity_row_index(
  values,
  patient_classes,
  primary_value,
  from_inpatient = rep(FALSE, length(values))
)

merge_prefer_severity(
  values,
  patient_classes,
  primary_value,
  from_inpatient = rep(FALSE, length(values))
)

merge_follow_severity(values, patient_classes, primary_value, severity_row)

episode_died_flag(rows, disposition_cols)

row_died_flag(rows, disposition_cols)

mark_episode_deaths(
  result,
  reference = result,
  disposition_cols = "disposition_category"
)
```

## Format

`merge_strategies` is a character vector of the valid strategy names.

## Arguments

- merge_fields:

  A named character vector mapping column names to strategy names.

- call:

  The environment errors are attributed to; see
  [`resolve_col()`](https://andrew-farrey.github.io/sysPrep/reference/resolve_col.md).

- values:

  The field's values across the episode's rows.

- patient_classes:

  The episode's patient classes, one per row.

- primary_value:

  The value on the episode's primary row (see
  [`pick_primary_row_index()`](https://andrew-farrey.github.io/sysPrep/reference/parse_mdt_updates.md)),
  used as the fallback.

- strategy:

  A single strategy name from `merge_strategies`.

- delimiter:

  The delimiter separating individual values within a field.

- severity_row:

  The position, within the episode's rows, of the record whose
  `prefer_severity` field won, or `NA` when none did.

- text, value:

  Single strings: the text to search and the value to look for in it.

- x:

  A vector of `DispositionCategory` values.

- rows:

  The episode rows (cleaned column names), with `.episode_id`.

- disposition_cols:

  Names of the disposition columns whose `DECEASED` value counts as a
  death, and which are set to `DECEASED` for an episode with a death.

- result:

  The collapsed episodes, with cleaned column names, and the
  `.episode_died` flag column from `episode_died_flag()`.

- reference:

  The data whose whole `C_Death` column gives the coding to write
  (`result` itself by default).

## Value

`merge_strategies` is a character vector. `check_merge_fields()` returns
`merge_fields` invisibly, or aborts. The `merge_*()` functions and
`merge_field_value()` return a single merged value. `contains_whole()`
returns a single logical. `disposition_severity()` returns an integer
rank per value (0 unknown, `none` or missing, 1 discharged, admit,
transferred or any other value, 2 deceased). `severity_row_index()`
returns an integer position or `NA`. `episode_died_flag()` returns a
logical per row, `TRUE` for every row of an episode in which any row
names a death. `mark_episode_deaths()` returns `result` without the
`.episode_died` column, and with `C_Death` affirmative and the
disposition `DECEASED` for each flagged episode.

## Details

`merge_strategies` is the set of strategy names accepted by
`merge_fields`. It is validated up front by `check_merge_fields()` and
listed again by `merge_field_value()`'s fallback error, so the two can
never drift apart. `merge_field_value()` dispatches one field's values
to the strategy named in `merge_fields`.

The strategies are:

- `concat`:

  Free-text merge: starting from `primary_value`, appends each other
  non-empty value unless the accumulated result already contains it as
  whole words or whole codes (`contains_whole()`). Text or a code that
  appears in one record but not the other is therefore kept, so extra
  detail or context is preserved: `"fall"` is not found in
  `"waterfall"`, the diagnosis code `"R10.9"` is not found in
  `"R10.90"`, and a SNOMED code is matched only as the whole number.
  Matching ignores case, punctuation, and spacing.

- `union_delimited`:

  Splits each value on `delimiter`, trims whitespace, and returns the
  union of unique parts (in order of first appearance) rejoined with the
  same delimiter.

- `union_ccdd`:

  For the ESSENCE `CCDD`/`CCDDParsed` structure `"CC-values|DD-values"`:
  `|` separates CC from DD (fixed by the ESSENCE convention, not
  user-configurable) and `delimiter` separates values within each half.
  Unions unique values within each half separately, then rejoins.

- `prefer_yes`:

  If any value is affirmative (case-insensitive `"Yes"`, `TRUE`, or
  `1`/`"1"` for 0/1-coded flag columns), keep that affirmative value;
  otherwise keep `primary_value`.

- `prefer_admission`:

  The value from whichever row's `patient_class` indicates an admission
  (Inpatient, Direct Admit, or Admitted), if that row has a non-missing
  value; otherwise `primary_value`.

- `prefer_severity`:

  For `DispositionCategory`: the most severe value across the episode's
  rows, whichever record carries it. `DECEASED` ranks above
  `TRANSFERRED`, `DISCHARGED` and `ADMIT` (equal), which rank above
  `UNKNOWN`, `none` (ESSENCE's lowercase value for no reported
  disposition), and a missing value (`disposition_severity()`, ignoring
  case). A value outside the six ESSENCE categories ranks with
  `DISCHARGED`. Among equally severe values the inpatient pull's record
  wins: it reflects the whole encounter of care, so an ED `ADMIT` or
  `TRANSFERRED` gives way to the inpatient record's `DISCHARGED`, and
  the result does not depend on whether the ED record also carries
  `HasBeenAdmitted`. Then another admission-class row's value is kept,
  then the primary row's. Deaths do not depend on the strategy chosen
  for either field: `episode_died_flag()` flags an episode for a fatal
  discharge value, affirmative `C_Death` or a `DECEASED`
  `DispositionCategory`, and `mark_episode_deaths()` then sets `C_Death`
  to affirmative (in the coding read from the whole `C_Death` column)
  and `DispositionCategory` to `DECEASED` for the episode, so the two
  fields never disagree. This holds for every episode, including a
  record with no linked counterpart.

- `follow_severity`:

  The value from the same record whose `prefer_severity` field won (the
  first such field in `merge_fields`), so a companion field such as
  `Discharge_Disposition` comes from the record that supplied
  `DispositionCategory`. If that record has no value for the field, or
  there is no `prefer_severity` field, the `prefer_admission` value is
  used instead, so the two fields can then differ.

- `prefer_primary`, `prefer_informative`, `earliest`, `max`:

  The primary row's value; the primary row's value unless it is
  uninformative (see
  [`is_informative()`](https://andrew-farrey.github.io/sysPrep/reference/resolve_merge_rules.md)),
  then the first informative value of another row; the earliest time;
  and the largest number. Each falls back to the primary row's value
  when nothing qualifies. See
  [`?resolve_merge_rules`](https://andrew-farrey.github.io/sysPrep/reference/resolve_merge_rules.md)
  for how every column gets a rule.

`check_merge_fields()` returns `NULL` unchanged, and otherwise aborts,
attributed to
[`link_encounters()`](https://andrew-farrey.github.io/sysPrep/reference/link_encounters.md),
unless `merge_fields` is a named character vector (possibly empty) whose
values are all valid strategies.
