# frozen_string_literal: true

RSpec.describe 'Gift a tile and send the invite' do
  let!(:project) { create(:project, title: 'Hedgerow Revival', public: true) }
  let!(:plot) { create(:plot, project:, title: 'Meadow Edge') }
  let!(:tile) { create(:tile, plot:, w3w: 'apple.mango.plum') }
  let!(:price) { create(:price, project:, amount_display: '$59.00 / year') }
  let!(:user) { create(:user, first_name: 'Freya', email: 'freya@example.com', password: 'a-long-password') }

  let(:stripe_customer_id) { 'cus_walkthrough' }
  let(:stripe_session_id) { 'cs_test_walkthrough' }
  let(:stripe_subscription_id) { 'sub_walkthrough' }

  before do
    ActionMailer::Base.deliveries.clear

    stub_stripe_api(:get, 200, 'customers/search', 'customers/search/empty', "query=email:'#{user.email}'")
    stub_stripe_api(:post, 200, 'customers', stripe_fixture('customers/create').merge(id: stripe_customer_id))
    stub_stripe_api(:post, 200, 'checkout/sessions', 'checkout_sessions/new')
    stub_stripe_api(:get, 200, "checkout/sessions/#{stripe_session_id}",
                    stripe_fixture('checkout_sessions/complete').merge(customer: stripe_customer_id, subscription: stripe_subscription_id))
    stub_stripe_api(:get, 200, "subscriptions/#{stripe_subscription_id}",
                    stripe_fixture('subscriptions/success').merge(customer: stripe_customer_id,
                                                                  metadata: { project: project.hashid, tile: tile.hashid, redemption_mode: 'gift' }))
  end

  it 'buys a tile as a gift and emails the recipient their invite' do
    visit new_user_session_path
    fill_in 'Email', with: user.email
    fill_in 'Password', with: 'a-long-password'
    click_on 'Sign in'
    expect(page).to have_content('Sign Out')

    visit tile_path(tile)
    choose 'someone else'
    capture 'choose to buy as a gift'
    click_on 'Pay & Subscribe'
    expect(page).to have_content('Stripe embedded checkout')
    capture 'checkout'

    # Stripe returns the user here once payment is complete
    visit checkout_success_path(session_id: stripe_session_id)
    expect(page).to have_content('Send as a gift')
    capture 'subscription ready to gift'

    fill_in 'Recipient name', with: 'Arya'
    fill_in 'Recipient email', with: 'arya@example.com'
    capture 'recipient details'
    click_on 'Create / Send Invitation'

    expect(page).to have_content('Invite successfully created.')
    capture 'invite sent'
    capture_email(delivered_email_to('arya@example.com'), 'invitation email')
  end
end
