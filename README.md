# Redmine Financial Reports

Adds an "Estimated time" column to the standard Redmine time entries report
at `/time_entries/report`.

The column shows `Issue#estimated_hours` and is rendered:

- in the HTML report,
- in the standard CSV export,
- in any third-party XLSX exporter that consumes `@report.hours` (each row gets
  an `'estimated_hours'` key).

## Behavior

- The column appears **only** when `issue` is selected as one of the grouping
  criteria.
- The value is filled **only** in the row where `criteria[level] == 'issue'`.
  On subtotal rows for other levels (user, activity, project, …) and on the
  total footer the cell is empty.
- When `Issue#estimated_hours` is `NULL`, the cell is empty (not `0.0`).
- Time entries without an issue (`issue_id IS NULL`) fall into the `[None]`
  group; the cell is empty there too.

## Compatibility

- Redmine **4.1.x** (Ruby 2.5–2.7, Rails 5.2).
- Coexists with `additional_tags` (which patches a different method,
  `load_available_criteria`).
- Designed to be picked up automatically by
  [redmine_xlsx_format_issue_exporter](https://github.com/two-pack/redmine_xlsx_format_issue_exporter)
  and similar XLSX exporters that read `@report.hours` — the patch enriches
  every hours row with an `'estimated_hours'` key.

## Implementation notes

- **Does not** add `estimated_hours` to `available_criteria`. That would force
  Redmine to GROUP BY the value, splitting the report by every distinct
  estimate.
- Uses `Module#prepend` for both `Redmine::Helpers::TimeReport` and
  `TimelogHelper` — no monkey-patching of core sources.
- Overrides two views (`timelog/report.html.erb`,
  `timelog/_report_criteria.html.erb`) via `prepend_view_path`. The originals
  remain untouched.
- One additional SQL query is executed per report build, only when `issue`
  is in the criteria: `Issue.where(id: ids).pluck(:id, :estimated_hours)`.
- A guard against double-prepend (`unless ancestors.include?`) protects
  development reload.

## Files

```
init.rb
lib/redmine_fin_reports/patches/time_report_patch.rb
lib/redmine_fin_reports/patches/timelog_helper_patch.rb
app/views/timelog/report.html.erb
app/views/timelog/_report_criteria.html.erb
```
