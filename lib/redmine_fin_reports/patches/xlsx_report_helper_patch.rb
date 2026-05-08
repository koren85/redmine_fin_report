# frozen_string_literal: true

module RedmineFinReports
  module Patches
    # Prepend onto RedmineXlsxFormatIssueExporter::XlsxReportHelper so that
    # the "Estimated time" column is also written into the XLSX export of
    # /time_entries/report.
    #
    # The third-party plugin builds its header row strictly from
    # report.criteria + report.periods + label_total_time and does not look
    # at @hours['estimated_hours'], so we override its two methods entirely
    # but mirror their structure 1:1 — the only added bits are the conditional
    # estimated_hours column in three places (header, content row, total row).
    module XlsxReportHelperPatch
      def report_to_xlsx(report)
        stream = StringIO.new(+'') # +'' is a mutable string copy (frozen_string_literal: true is on)
        workbook = WriteXLSX.new(stream)
        worksheet = workbook.add_worksheet

        columns_width = []

        headers = report.criteria.collect do |criteria|
          l_or_humanize(report.available_criteria[criteria][:label])
        end
        headers << l(:field_estimated_hours) if report.criteria.include?('issue')
        headers += report.periods
        headers << l(:label_total_time)

        start_period_index = headers.count
        worksheet.freeze_panes(1, start_period_index)
        write_header_row(workbook, worksheet, headers, columns_width)

        row_index = 0
        row_index = report_criteria_to_xlsx(workbook, worksheet, row_index, start_period_index, columns_width,
                                            report.available_criteria, report.columns, report.criteria,
                                            report.periods, report.hours)

        str_total = l(:label_total_time)
        row = [str_total] + [''] * (report.criteria.size - 1)
        if report.criteria.include?('issue')
          est_total = report.estimated_hours_by_issue.values.compact.sum
          row << (est_total > 0 ? est_total : '')
        end
        total = 0
        report.periods.each do |period|
          sum = sum_hours(select_hours(report.hours, report.columns, period.to_s))
          total += sum
          row << (sum > 0 ? sum : '')
        end
        row << total
        write_item_row(workbook, worksheet, row, row_index, start_period_index, columns_width)
        row_index += 1

        headers.size.times do |index|
          worksheet.set_column(index, index, columns_width[index])
        end

        workbook.close
        stream.string
      end

      def report_criteria_to_xlsx(workbook, worksheet, row_index, start_period_index, columns_width,
                                  available_criteria, columns, criteria, periods, hours, level = 0)
        hours.collect { |h| h[criteria[level]].to_s }.uniq.each do |value|
          hours_for_value = select_hours(hours, criteria[level], value)
          next if hours_for_value.empty?

          row = [''] * level
          row << format_criteria_value(available_criteria[criteria[level]], value, false).to_s
          row += [''] * (criteria.length - level - 1)

          if criteria.include?('issue')
            issue_index = criteria.index('issue')
            if criteria[level] == 'issue' && value.to_s.present?
              est = hours_for_value.first && hours_for_value.first['estimated_hours']
              row << (est.to_f > 0 ? est : '')
            elsif level < issue_index
              sub_est = hours_for_value.each_with_object({}) { |h, m| m[h['issue']] = h['estimated_hours'] if h['issue'] }.values.compact.sum
              row << (sub_est > 0 ? sub_est : '')
            else
              row << ''
            end
          end

          total = 0
          periods.each do |period|
            sum = sum_hours(select_hours(hours_for_value, columns, period.to_s))
            total += sum
            row << (sum > 0 ? sum : '')
          end
          row << total

          write_item_row(workbook, worksheet, row, row_index, start_period_index, columns_width)
          row_index += 1

          if criteria.length > level + 1
            row_index = report_criteria_to_xlsx(workbook, worksheet, row_index, start_period_index, columns_width,
                                                available_criteria, columns, criteria, periods, hours_for_value,
                                                level + 1)
          end
        end
        row_index
      end
    end
  end
end
