# frozen_string_literal: true

RSpec.describe RedemptionReminderMailer do
  subject(:mail) { described_class.with(subscription:).reminder.tap(&:deliver_now) }

  let(:project) do
    create(:project, redemption_reminder_subject: 'Redeem your tile', redemption_reminder_body: 'Redeem it or **gift** it')
  end
  let(:subscriber) { create(:user, first_name: 'Freya') }
  let(:subscription) { create(:subscription, project:, subscriber:, redeemer: nil) }
  let(:html) { mail.html_part.body.decoded }

  it 'goes to the subscriber with the project subject' do
    expect(mail).to have_attributes(to: [subscriber.email], subject: 'Redeem your tile')
  end

  it 'surrounds the project text with a greeting and a button to redeem or gift' do
    expect(html).to match(%r{Hey Freya,.*<strong>gift</strong>.*Redeem or gift your subscription}m)
  end

  it 'links the button to the subscription' do
    expect(html).to include(%(href="#{subscription_url(subscription)}"))
  end

  it 'ends with the organisation name and postal address' do
    expect(html).to include(LandgrabService.email_organisation_name, LandgrabService.email_postal_address)
  end
end
