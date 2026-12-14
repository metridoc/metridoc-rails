class AddExportImportTimestampsToKeyserverReports < ActiveRecord::Migration[8.1]
  def change
    rename_column :keyserver_reports, :downloaded, :imported_at
    add_column    :keyserver_reports, :exported_at, :datetime
  end
end
