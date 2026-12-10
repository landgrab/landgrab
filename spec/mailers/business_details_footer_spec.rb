# frozen_string_literal: true

RSpec.describe ApplicationMailer, 'business details footer' do
  def expect_business_details(mail)
    expect(mail.html_part&.body&.decoded || mail.body.decoded)
      .to include(LandgrabService.email_organisation_name, LandgrabService.email_postal_address)
  end

  it 'is on gift invitations' do
    subscription = create(:subscription, subscriber: create(:user))
    invite = create(:redemption_invite, subscription:, recipient_email: 'friend@example.com', token: 'abc')

    expect_business_details(RedemptionInviteMailer.invite(invite))
  end

  it 'is on password reset emails' do
    user = create(:user)

    expect_business_details(Devise::Mailer.reset_password_instructions(user, 'token'))
  end

  it 'is sent from the site name, like all other emails' do
    mail = Devise::Mailer.reset_password_instructions(create(:user), 'token')

    expect(mail[:from].value).to eq(ApplicationMailer.default[:from])
  end
end
