# frozen_string_literal: true

class AddSubscriptionConfirmationCopyToProjects < ActiveRecord::Migration[8.1]
  def change
    add_column :projects, :subscription_confirmation_subject, :string
    add_column :projects, :subscription_confirmation_body, :text
  end
end
