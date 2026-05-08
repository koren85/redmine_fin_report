# frozen_string_literal: true

module RedmineFinReports
  module Patches
    module TimeReportPatch
      def estimated_hours_by_issue
        return @_estimated_hours_by_issue if defined?(@_estimated_hours_by_issue)

        @_estimated_hours_by_issue =
          if @criteria.include?('issue') && @hours.present?
            ids = @hours.map { |row| row['issue'] }.compact.uniq
            ids.empty? ? {} : Issue.where(id: ids).pluck(:id, :estimated_hours).to_h
          else
            {}
          end
      end

      private

      def run
        super
        return if @hours.blank?
        return unless @criteria.include?('issue')

        map = estimated_hours_by_issue
        @hours.each do |row|
          row['estimated_hours'] = map[row['issue']] if row['issue']
        end
      end
    end
  end
end
