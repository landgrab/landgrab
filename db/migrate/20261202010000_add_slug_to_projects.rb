# frozen_string_literal: true

class AddSlugToProjects < ActiveRecord::Migration[8.1]
  def up
    add_column :projects, :slug, :string
    backfill_slugs
    change_column_null :projects, :slug, false
    add_index :projects, :slug, unique: true
  end

  def down
    remove_column :projects, :slug
  end

  private

  def backfill_slugs
    taken = []
    select_rows('SELECT id, title FROM projects ORDER BY id').each do |id, title|
      base = title.to_s.parameterize.presence || "project-#{id}"
      slug = base
      slug = "#{base}-#{taken.count(base) + 1}" if taken.include?(base)
      taken << base
      execute("UPDATE projects SET slug = #{quote(slug)} WHERE id = #{id.to_i}")
    end
  end
end
