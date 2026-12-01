# frozen_string_literal: true

# Generalises bulletin_deliveries into email_deliveries (single table inheritance), so any kind of email
# can be recorded. What an email was sent for is a polymorphic "deliverable"; anything else specific to a
# kind of email goes in metadata.
class CreateEmailDeliveries < ActiveRecord::Migration[8.1]
  def up
    remove_foreign_key :bulletin_deliveries, :bulletins
    remove_index :bulletin_deliveries, %i[bulletin_id user_id]
    remove_index :bulletin_deliveries, :bulletin_id

    rename_table :bulletin_deliveries, :email_deliveries
    rename_column :email_deliveries, :bulletin_id, :deliverable_id
    change_column_null :email_deliveries, :deliverable_id, true

    add_column :email_deliveries, :type, :string
    add_column :email_deliveries, :deliverable_type, :string
    add_column :email_deliveries, :subject, :string
    add_column :email_deliveries, :metadata, :jsonb, null: false, default: {}

    # A confirmed bulletin can't change, so its current subject is what was sent
    execute <<~SQL.squish
      UPDATE email_deliveries
      SET type = 'BulletinDelivery', deliverable_type = 'Bulletin', subject = bulletins.subject
      FROM bulletins
      WHERE bulletins.id = email_deliveries.deliverable_id
    SQL

    change_column_null :email_deliveries, :type, false
    add_index :email_deliveries, %i[deliverable_type deliverable_id]
  end

  def down
    remove_index :email_deliveries, %i[deliverable_type deliverable_id]
    execute "DELETE FROM email_deliveries WHERE type <> 'BulletinDelivery'"

    remove_column :email_deliveries, :metadata
    remove_column :email_deliveries, :subject
    remove_column :email_deliveries, :deliverable_type
    remove_column :email_deliveries, :type

    change_column_null :email_deliveries, :deliverable_id, false
    rename_column :email_deliveries, :deliverable_id, :bulletin_id
    rename_table :email_deliveries, :bulletin_deliveries

    add_index :bulletin_deliveries, :bulletin_id
    add_index :bulletin_deliveries, %i[bulletin_id user_id], unique: true
    add_foreign_key :bulletin_deliveries, :bulletins
  end
end
