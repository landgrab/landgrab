# frozen_string_literal: true

class AddRedemptionReminderCopyToProjects < ActiveRecord::Migration[8.1]
  def change
    add_column :projects, :redemption_reminder_subject, :string
    add_column :projects, :redemption_reminder_body, :text
  end
end
