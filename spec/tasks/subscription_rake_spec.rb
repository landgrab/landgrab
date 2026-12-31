# frozen_string_literal: true

require 'rails_helper'
require 'rake'

RSpec.describe 'subscription rake tasks' do # rubocop:disable RSpec/DescribeClass
  before do
    Rails.application.load_tasks unless Rake::Task.task_defined?('subscription:fake_subscription')
  end

  def run(name)
    Rake::Task[name].reenable
    Rake::Task[name].invoke
  end

  it 'creates fake subscriptions on available tiles, in the project of each tile' do
    tile = create(:tile, plot: create(:plot))

    run('subscription:fake_subscription')

    expect(Subscription.sole).to have_attributes(tile:, project: tile.project)
  end

  it 'creates externally paid subscriptions in the named project' do
    project = create(:project)
    allow(ENV).to receive(:fetch).and_call_original
    allow(ENV).to receive(:fetch).with('PROJECT').and_return(project.slug)

    run('subscription:create_external')

    expect(Subscription.pluck(:project_id)).to eq([project.id] * 3)
  end

  it 'reports a subscription whose Stripe customer is not that of its subscriber' do
    subscriber = create(:user, stripe_customer_id: 'cus_local')
    subscription = create(:subscription, subscriber:)
    allow(Stripe::Subscription).to receive(:retrieve).and_return(Stripe::Subscription.construct_from(customer: 'cus_other'))

    expect { run('subscription:validate_stripe_customer_ownership') }
      .to output(/Subscription #{subscription.hashid} .* mismatched customer_id: cus_other/).to_stdout
  end

  context 'when a subscription is missing from Stripe' do
    let(:subscriber) { create(:user, stripe_customer_id: 'cus_local') }
    let!(:missing) { create(:subscription, subscriber:) }
    let!(:other) { create(:subscription, subscriber:) }

    before do
      error = Stripe::InvalidRequestError.new('No such subscription', 'id', code: 'resource_missing')
      allow(Stripe::Subscription).to receive(:retrieve).with(missing.stripe_id).and_raise(error)
      allow(Stripe::Subscription).to receive(:retrieve).with(other.stripe_id)
                                                       .and_return(Stripe::Subscription.construct_from(customer: 'cus_other'))
    end

    it 'reports it and carries on to the next' do
      expect { run('subscription:validate_stripe_customer_ownership') }
        .to output(/#{missing.hashid} .* NOT FOUND in Stripe.*#{other.hashid} .* mismatched customer_id/m).to_stdout
    end
  end
end
