# Redmine Financial Reports

Adds an "Estimated time" column to the standard Redmine time entries report
at `/time_entries/report`.

The column shows `Issue#estimated_hours` and is rendered:

- in the HTML report,
- in the standard CSV export,
- in the XLSX export produced by
  [redmine_xlsx_format_issue_exporter](https://github.com/two-pack/redmine_xlsx_format_issue_exporter)
  (when the plugin is installed; we prepend our own module onto its
  `XlsxReportHelper` — the third-party plugin itself is not modified).

## Behavior

- The column appears **only** when `issue` is selected as one of the grouping
  criteria.
- Cell value depends on the row level:
  - On the row whose level corresponds to `issue` — `Issue#estimated_hours`.
  - On subtotal rows **above** `issue` in the criteria order (e.g. `user` in
    `criteria=[user, issue]`) — the sum of `estimated_hours` of the unique
    issues in that group.
  - On rows **below** `issue` (e.g. `activity` in
    `criteria=[user, issue, activity]`) — empty.
  - On the footer total — the sum of `estimated_hours` of all unique issues
    in the report (issues that span multiple users are counted once).
- When `Issue#estimated_hours` is `NULL`, the cell is empty (not `0.0`).
- Time entries without an issue (`issue_id IS NULL`) fall into the `[None]`
  group; the cell is empty there too.

## Compatibility

- Redmine **4.1.x** (Ruby 2.5–2.7, Rails 5.2).
- Coexists with `additional_tags` (which patches a different method,
  `load_available_criteria`).
- XLSX integration is conditional: if
  `RedmineXlsxFormatIssueExporter::XlsxReportHelper` is loaded, we prepend our
  patch onto it; otherwise the prepend is silently skipped and the plugin works
  for HTML and CSV only.

## Implementation notes

- **Does not** add `estimated_hours` to `available_criteria`. That would force
  Redmine to GROUP BY the value, splitting the report by every distinct
  estimate.
- Uses `Module#prepend` for `Redmine::Helpers::TimeReport`, `TimelogHelper`
  and (conditionally) `RedmineXlsxFormatIssueExporter::XlsxReportHelper` — no
  monkey-patching of core or third-party sources.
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
lib/redmine_fin_reports/patches/xlsx_report_helper_patch.rb
app/views/timelog/report.html.erb
app/views/timelog/_report_criteria.html.erb
```
