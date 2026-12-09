# frozen_string_literal: true

class AddTrialFieldsToSubscriptions < ActiveRecord::Migration[8.1]
  def change
    add_column :subscriptions, :trial_started_at, :datetime
    add_reference :subscriptions, :trial_referrer, foreign_key: { to_table: :users }, index: true
  end
end
