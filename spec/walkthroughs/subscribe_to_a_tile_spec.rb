# frozen_string_literal: true

RSpec.describe 'Subscribe to a tile' do
  let!(:project) { create(:project, title: 'Hedgerow Revival', public: true) }
  let!(:plot) { create(:plot, project:, title: 'Meadow Edge') }
  let!(:tile) { create(:tile, plot:, w3w: 'apple.mango.plum') }
  let!(:price) { create(:price, project:, amount_display: '$59.00 / year') }
  let!(:user) { create(:user, email: 'freya@example.com', password: 'a-long-password') }

  let(:stripe_customer_id) { 'cus_walkthrough' }
  let(:stripe_session_id) { 'cs_test_walkthrough' }
  let(:stripe_subscription_id) { 'sub_walkthrough' }

  before do
    stub_stripe_api(:get, 200, 'customers/search', 'customers/search/empty', "query=email:'#{user.email}'")
    stub_stripe_api(:post, 200, 'customers', stripe_fixture('customers/create').merge(id: stripe_customer_id))
    stub_stripe_api(:post, 200, 'checkout/sessions', 'checkout_sessions/new')
    stub_stripe_api(:get, 200, "checkout/sessions/#{stripe_session_id}",
                    stripe_fixture('checkout_sessions/complete').merge(customer: stripe_customer_id, subscription: stripe_subscription_id))
    stub_stripe_api(:get, 200, "subscriptions/#{stripe_subscription_id}",
                    stripe_fixture('subscriptions/success').merge(customer: stripe_customer_id,
                                                                  metadata: { project: project.hashid, tile: tile.hashid, redemption_mode: 'self' }))
  end

  it 'takes a signed-in user from a tile through checkout to their subscription' do
    visit new_user_session_path
    fill_in 'Email', with: user.email
    fill_in 'Password', with: 'a-long-password'
    click_on 'Sign in'
    expect(page).to have_content('Sign Out')

    visit tile_path(tile)
    expect(page).to have_content('apple.mango.plum')
    expect(page).to have_button('Pay & Subscribe')
    capture 'tile with subscription options'

    choose 'myself'
    click_on 'Pay & Subscribe'
    expect(page).to have_content('You are subscribing to')
    expect(page).to have_content('Stripe embedded checkout')
    capture 'checkout'

    # Stripe returns the user here once payment is complete
    visit checkout_success_path(session_id: stripe_session_id)
    expect(page).to have_content('Subscription created successfully!')
    capture 'subscription created'
  end
end
