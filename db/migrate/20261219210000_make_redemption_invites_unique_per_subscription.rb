# frozen_string_literal: true

# A subscription has at most one redemption invite. Where a subscription already has several, only the latest is kept
# (the others' links stop working); the deliveries of the removed invites are kept, no longer pointing at an invite.
class MakeRedemptionInvitesUniquePerSubscription < ActiveRecord::Migration[8.1]
  def up
    execute <<~SQL.squish
      UPDATE email_deliveries
      SET deliverable_id = NULL, deliverable_type = NULL
      WHERE deliverable_type = 'RedemptionInvite'
        AND deliverable_id IN (#{superseded_invite_ids_sql})
    SQL
    execute "DELETE FROM redemption_invites WHERE id IN (#{superseded_invite_ids_sql})"

    remove_index :redemption_invites, :subscription_id
    add_index :redemption_invites, :subscription_id, unique: true
  end

  def down
    remove_index :redemption_invites, :subscription_id
    add_index :redemption_invites, :subscription_id
  end

  private

  def superseded_invite_ids_sql
    <<~SQL.squish
      SELECT id FROM redemption_invites
      WHERE id NOT IN (SELECT MAX(id) FROM redemption_invites GROUP BY subscription_id)
    SQL
  end
end
