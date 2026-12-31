# frozen_string_literal: true

namespace :subscription do
  desc 'Refresh Stripe statuses'
  task refresh_stripe_statuses: :environment do
    Subscription.find_each do |s|
      next if s.stripe_id.nil? || s.stripe_id.start_with?('sub_fake', Subscription::EXTERNALLY_PAID_PREFIX)

      StripeSubscriptionCreateOrRefreshJob.perform_later(s.stripe_id)
    end
  end

  desc 'Create fake subscription for testing'
  task fake_subscription: :environment do
    n = Integer(ENV.fetch('COUNT', '3'), 10)
    Tile.available.where.not(plot_id: nil).includes(plot: :project).sample(n).each do |tile|
      fake_id = Array.new(8) { rand(0..9) }.join
      Subscription.create!(
        stripe_id: "sub_fake#{fake_id}",
        stripe_status: :trialing,
        project: tile.project,
        tile:
      )
    end
  end

  desc 'Create externally paid subscriptions (PROJECT=slug)'
  task create_external: :environment do
    n = Integer(ENV.fetch('COUNT', '3'), 10)
    project = Project.find_from_param!(ENV.fetch('PROJECT') { abort 'Set PROJECT to the slug of the project they belong to' })
    n.times do
      fake_id = Array.new(8) { rand(0..9) }.join
      Subscription.create!(
        stripe_id: "#{Subscription::EXTERNALLY_PAID_PREFIX}#{fake_id}",
        stripe_status: :active,
        project:
      )
    end
  end

  desc 'Validate Stripe Customer Ownership'
  task validate_stripe_customer_ownership: :environment do
    Subscription.joins(:subscriber).includes(:subscriber).find_each do |subscr|
      next if subscr.stripe_status_canceled? || subscr.stripe_id.start_with?('sub_fake', Subscription::EXTERNALLY_PAID_PREFIX)

      stripe_sub = Stripe::Subscription.retrieve(subscr.stripe_id).to_hash
      customer_id = stripe_sub.fetch(:customer)

      next if customer_id == subscr.subscriber.stripe_customer_id

      puts "Subscription #{subscr.hashid} (stripe:#{subscr.stripe_id}) has mismatched customer_id: #{customer_id}"
      puts "User.find_by_hashid!('#{subscr.subscriber.hashid}').update!(stripe_customer_id: '#{customer_id}')"
    rescue Stripe::InvalidRequestError => e
      raise unless e.code == 'resource_missing'

      puts "Subscription #{subscr.hashid} (stripe:#{subscr.stripe_id}) NOT FOUND in Stripe"
    end
  end
end
