# frozen_string_literal: true

class RequireProjectOnPlots < ActiveRecord::Migration[8.1]
  def up
    backfill_project_less_plots
    change_column_null :plots, :project_id, false
  end

  def down
    change_column_null :plots, :project_id, true
  end

  private

  # Only safe to guess when there is a single project; otherwise an admin must assign them first
  def backfill_project_less_plots
    orphans = select_value('SELECT COUNT(*) FROM plots WHERE project_id IS NULL').to_i
    return if orphans.zero?

    project_ids = select_values('SELECT id FROM projects')
    raise "#{orphans} plot(s) have no project and there are #{project_ids.size} projects; assign them in the admin first" unless project_ids.one?

    execute("UPDATE plots SET project_id = #{project_ids.first.to_i} WHERE project_id IS NULL")
  end
end
