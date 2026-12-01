# frozen_string_literal: true

class AddTileReminderFields < ActiveRecord::Migration[8.1]
  def change
    add_column :subscriptions, :redeemed_at, :datetime
    add_column :projects, :tile_reminder_subject, :string
    add_column :projects, :tile_reminder_body, :text
  end
end
