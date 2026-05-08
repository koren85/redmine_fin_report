# frozen_string_literal: true

module RedmineFinReports
  module Patches
    module TimelogHelperPatch
      def report_to_csv(report)
        Redmine::Export::CSV.generate(:encoding => params[:encoding]) do |csv|
          headers = report.criteria.collect { |criteria| l_or_humanize(report.available_criteria[criteria][:label]) }
          headers << l(:field_estimated_hours) if report.criteria.include?('issue')
          headers += report.periods
          headers << l(:label_total_time)
          csv << headers

          report_criteria_to_csv(csv, report.available_criteria, report.columns, report.criteria, report.periods, report.hours)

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
          csv << row
        end
      end

      def report_criteria_to_csv(csv, available_criteria, columns, criteria, periods, hours, level = 0)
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
          csv << row

          if criteria.length > level + 1
            report_criteria_to_csv(csv, available_criteria, columns, criteria, periods, hours_for_value, level + 1)
          end
        end
      end
    end
  end
end
