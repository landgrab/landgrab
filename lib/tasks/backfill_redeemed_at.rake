# frozen_string_literal: true

namespace :subscription do
  desc 'Back-fill redeemed_at for redeemed subscriptions that lack it (the later of the redeemer joining and the subscription being created)'
  task backfill_redeemed_at: :environment do
    updated = Subscription.where.not(redeemer_id: nil).where(redeemed_at: nil).includes(:redeemer).find_each.sum do |subscription|
      subscription.update_columns(redeemed_at: [subscription.redeemer.created_at, subscription.created_at].max) # rubocop:disable Rails/SkipsModelValidations
      1
    end
    puts "Back-filled redeemed_at on #{updated} subscriptions"
  end
end
