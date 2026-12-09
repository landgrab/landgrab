# frozen_string_literal: true

RSpec.describe 'Redeem a gifted tile' do
  let!(:project) { create(:project, title: 'Hedgerow Revival', public: true) }
  let!(:plot) { create(:plot, project:, title: 'Meadow Edge') }
  let!(:tile) { create(:tile, plot:, w3w: 'apple.mango.plum') }
  let(:giver) { create(:user, first_name: 'Freya', last_name: 'Stark') }
  let(:subscription) { create(:subscription, project:, subscriber: giver) }
  let(:invite) { create(:redemption_invite, subscription:, recipient_name: 'Arya', recipient_email: 'arya@example.com') }

  before { ActionMailer::Base.deliveries.clear }

  it 'lets the recipient follow their invite, register and choose a tile' do
    mail = RedemptionInviteMailer.invite(invite).tap(&:deliver_now)
    capture_email(mail, 'invitation email')

    # The "Connect to your gift" link in the email (which is addressed to the site's mailer host)
    link = Nokogiri::HTML(mail.html_part&.body&.decoded || mail.body.decoded).at_css('a[href*="/invites/"]')['href']
    visit URI.parse(link).request_uri

    expect(page).to have_button('Register')
    expect(page).to have_field('Email', with: 'arya@example.com')
    capture 'register to redeem'

    fill_in 'First name', with: 'Arya'
    fill_in 'Last name', with: 'Stark'
    fill_in 'Password', with: 'a-long-password', match: :prefer_exact
    fill_in 'Confirm password', with: 'a-long-password'
    click_on 'Register'

    expect(page).to have_content("you've redeemed this subscription")
    capture 'gift redeemed'

    visit find_tile_project_path(project)
    click_on 'apple.mango.plum'
    expect(page).to have_button('Choose this tile')
    capture 'choose a tile'

    click_on 'Choose this tile'
    expect(page).to have_content('apple.mango.plum')
    capture 'tile chosen'
  end
end
