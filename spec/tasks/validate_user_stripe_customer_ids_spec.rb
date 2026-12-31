# frozen_string_literal: true

require 'rails_helper'
require 'rake'

RSpec.describe 'validate:user_stripe_customer_ids' do # rubocop:disable RSpec/DescribeClass
  let(:without_email) { Stripe::Customer.construct_from(id: 'cus_noemail', name: 'Ada', email: nil) }

  before do
    Rails.application.load_tasks unless Rake::Task.task_defined?('validate:user_stripe_customer_ids')
    Rake::Task['validate:user_stripe_customer_ids'].reenable
  end

  def stub_customers(retrieved:)
    allow(Stripe::Customer).to receive_messages(retrieve: Stripe::Customer.construct_from(retrieved),
                                                list: Stripe::ListObject.construct_from(data: [], has_more: false))
  end

  it 'reports a customer deleted in Stripe as deleted, not as mismatched' do
    user = create(:user, stripe_customer_id: 'cus_gone')
    stub_customers(retrieved: { id: 'cus_gone', deleted: true })

    expect { Rake::Task['validate:user_stripe_customer_ids'].invoke }
      .to output(/\A(?!.*mismatch).*User##{user.hashid} DELETED in Stripe/m).to_stdout
  end

  it 'carries on past Stripe customers that have no email address' do
    customers = Stripe::ListObject.construct_from(data: [])
    allow(Stripe::Customer).to receive(:list).and_return(customers)
    allow(customers).to receive(:auto_paging_each).and_yield(without_email)

    expect { Rake::Task['validate:user_stripe_customer_ids'].invoke }
      .to output(/StripeCustomer#cus_noemail .* NOT FOUND locally.*Checks complete!/m).to_stdout
  end
end
