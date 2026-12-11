# frozen_string_literal: true

RSpec.describe TileReminderMailer do
  subject(:mail) { described_class.with(subscription:).reminder.tap(&:deliver_now) }

  let(:project) { create(:project, tile_reminder_subject: 'Pick a tile', tile_reminder_body: 'Come and **choose** one') }
  let(:redeemer) { create(:user, first_name: 'Freya') }
  let(:subscription) { create(:subscription, project:, redeemer:) }
  let(:html) { mail.html_part.body.decoded }

  it 'goes to the redeemer with the project subject' do
    expect(mail).to have_attributes(to: [redeemer.email], subject: 'Pick a tile')
  end

  it 'surrounds the project text with a greeting and a button to choose a tile' do
    expect(html).to match(%r{Hey Freya,.*<strong>choose</strong>.*Choose your tile}m)
  end

  it 'links the button to the subscription' do
    expect(html).to include(%(href="#{subscription_url(subscription)}"))
  end

  it 'ends with the organisation name and postal address' do
    expect(html).to include(LandgrabService.email_organisation_name, LandgrabService.email_postal_address)
  end
end
