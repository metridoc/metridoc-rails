class RemoveReportQueryAndReportTemplate < ActiveRecord::Migration[8.1]
  def change
    drop_table :report_queries do |t|
      t.bigint "report_template_id"
      t.integer "owner_id", null: false
      t.string "name", null: false
      t.string "comments"
      t.text "select_section"
      t.string "from_section"
      t.string "where_section"
      t.string "group_by_section"
      t.text "order_section"
      t.string "order_direction_section"
      t.string "status"
      t.datetime "last_run_at", precision: nil
      t.string "last_error_message"
      t.string "output_file_name"
      t.datetime "created_at", precision: nil, null: false
      t.datetime "updated_at", precision: nil, null: false
      t.integer "total_rows_to_process"
      t.integer "n_rows_processed"
      t.string "full_sql"
      t.index ["report_template_id"], name: "index_report_queries_on_report_template_id"
    end

    drop_table :report_templates do |t|
      t.string "name", null: false
      t.string "comments"
      t.text "select_section"
      t.string "from_section"
      t.string "where_section"
      t.string "group_by_section"
      t.text "order_section"
      t.string "order_direction_section"
      t.datetime "created_at", precision: nil, null: false
      t.datetime "updated_at", precision: nil, null: false
      t.string "full_sql"
    end

    drop_table :report_template_join_clauses do |t|
      t.string "keyword"
      t.string "table"
      t.string "on_keys"
      t.bigint "report_template_id", null: false
      t.datetime "created_at", precision: nil, null: false
      t.datetime "updated_at", precision: nil, null: false
      t.index ["report_template_id"], name: "index_report_template_join_clauses_on_report_template_id"
    end

    drop_table :report_query_join_clauses do |t|
      t.string "keyword"
      t.string "table"
      t.string "on_keys"
      t.bigint "report_query_id", null: false
      t.datetime "created_at", precision: nil, null: false
      t.datetime "updated_at", precision: nil, null: false
      t.index ["report_query_id"], name: "index_report_query_join_clauses_on_report_query_id"
    end
  end

  reversible do |dir|
    dir.up { execute "DELETE FROM user_role_sections WHERE lower(section) = 'report'" }
  end
end
