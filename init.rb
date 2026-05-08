# frozen_string_literal: true

require File.expand_path('../lib/redmine_fin_reports/patches/time_report_patch', __FILE__)
require File.expand_path('../lib/redmine_fin_reports/patches/timelog_helper_patch', __FILE__)
require File.expand_path('../lib/redmine_fin_reports/patches/xlsx_report_helper_patch', __FILE__)

Redmine::Plugin.register :redmine_fin_reports do
  name        'Redmine Financial Reports'
  author      'aleksandr chernayev'
  description 'Adds estimated hours column to /time_entries/report'
  version     '0.1.0'
  requires_redmine version_or_higher: '4.1.0'
end

Rails.configuration.to_prepare do
  views_path = File.expand_path('../app/views', __FILE__)
  unless ActionController::Base.view_paths.collect(&:to_s).include?(views_path)
    ActionController::Base.prepend_view_path(views_path)
  end

  unless Redmine::Helpers::TimeReport.ancestors.include?(RedmineFinReports::Patches::TimeReportPatch)
    Redmine::Helpers::TimeReport.prepend RedmineFinReports::Patches::TimeReportPatch
  end

  unless TimelogHelper.ancestors.include?(RedmineFinReports::Patches::TimelogHelperPatch)
    TimelogHelper.prepend RedmineFinReports::Patches::TimelogHelperPatch
  end

  # Prepend onto TimelogControllerPatch (the module that the third-party XLSX
  # plugin itself prepends into TimelogController). Prepending onto
  # XlsxReportHelper directly does NOT cascade into TimelogController, because
  # XlsxReportHelper is *included* into TimelogControllerPatch — Ruby snapshots
  # the include's ancestor chain, so a later prepend on the module is invisible
  # to the class. Prepending onto TimelogControllerPatch works because it is
  # itself prepended (not included) into TimelogController, and prepend cascades
  # through prepend.
  if defined?(RedmineXlsxFormatIssueExporter::TimelogControllerPatch)
    unless RedmineXlsxFormatIssueExporter::TimelogControllerPatch.ancestors.include?(RedmineFinReports::Patches::XlsxReportHelperPatch)
      RedmineXlsxFormatIssueExporter::TimelogControllerPatch.prepend RedmineFinReports::Patches::XlsxReportHelperPatch
    end
  end
end
