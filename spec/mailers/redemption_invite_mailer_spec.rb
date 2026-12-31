# frozen_string_literal: true

RSpec.describe RedemptionInviteMailer do
  subject(:html) { described_class.invite(invite).body.decoded }

  let(:project) { create(:project, subscriber_benefits: "## Benefits\n\n[our plots](/about)") }
  let(:invite) { create(:redemption_invite, recipient_email: 'gift@example.com', subscription: create(:subscription, project:, subscriber: create(:user))) }

  it 'makes relative links in the subscriber benefits absolute' do
    expect(html).to include(%(href="#{Rails.application.routes.url_helpers.root_url}about"))
  end

  it 'keeps formatting such as headings' do
    expect(html).to include('Benefits</h2>')
  end
end
