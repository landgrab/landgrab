# frozen_string_literal: true

RSpec.describe SubscriptionConfirmationMailer do
  subject(:mail) { described_class.with(subscription:).confirmation.tap(&:deliver_now) }

  let(:project) { create(:project, subscription_confirmation_subject: 'Thanks for subscribing', subscription_confirmation_body: 'We are **glad** you are here') }
  let(:subscriber) { create(:user, first_name: 'Freya') }
  let(:redeemer) { subscriber }
  let(:tile) { nil }
  let(:stripe_status) { 'active' }
  let(:subscription) { create(:subscription, project:, subscriber:, redeemer:, tile:, stripe_status:) }
  let(:html) { mail.html_part.body.decoded }

  it 'goes to the subscriber with the project subject' do
    expect(mail).to have_attributes(to: [subscriber.email], subject: 'Thanks for subscribing')
  end

  it 'greets the subscriber, then shows the project intro' do
    expect(html).to match(%r{Hey Freya,.*<strong>glad</strong>}m)
  end

  it 'links to the subscription' do
    expect(html).to include(%(href="#{subscription_url(subscription)}"), 'View your subscription')
  end

  it 'ends with the organisation name and postal address' do
    expect(html).to include(LandgrabService.email_organisation_name, LandgrabService.email_postal_address)
  end

  context 'when the subscription is a free trial' do
    let(:stripe_status) { 'trialing' }

    it 'says so' do
      expect(html).to include('free trial')
    end
  end

  context 'when the subscription is not a free trial' do
    it 'does not mention a trial' do
      expect(html).not_to include('free trial')
    end
  end

  context 'when the subscription has no redeemer' do
    let(:redeemer) { nil }

    it 'nudges the subscriber to redeem or gift it' do
      expect(html).to include('redeem your subscription yourself')
    end

    it 'does not nudge anyone to choose a tile' do
      expect(html).not_to include('choose')
    end
  end

  context 'when a gift invite has already been created' do
    let(:redeemer) { nil }

    it 'does not ask the subscriber to redeem or gift it' do
      create(:redemption_invite, subscription:)

      expect(html).not_to include('redeem your subscription yourself')
    end
  end

  context 'when the subscriber redeemed it but has no tile' do
    it 'nudges them to choose a tile, linking to the project find-a-tile page' do
      expect(html).to include('choose your tile', %(href="#{find_tile_project_url(project)}"))
    end
  end

  context 'when someone else redeemed it and has no tile' do
    let(:redeemer) { create(:user, first_name: 'Orla') }

    it 'says the redeemer should choose a tile' do
      expect(html).to include('for Orla to choose a tile')
    end

    it 'has no find-a-tile button' do
      expect(html).not_to include(find_tile_project_url(project))
    end
  end

  context 'when a tile has been chosen' do
    let(:tile) { create(:tile, plot: create(:plot, project:)) }

    it 'links to the tile' do
      expect(html).to include(%(href="#{tile_url(tile)}"))
    end

    it 'nudges nothing' do
      expect(html).not_to include('The next step')
    end
  end

  context 'when a tile is chosen but there is no redeemer' do
    let(:redeemer) { nil }
    let(:tile) { create(:tile, plot: create(:plot, project:)) }

    it 'links to the tile and still nudges to redeem or gift' do
      expect(html).to include(%(href="#{tile_url(tile)}"), 'redeem your subscription yourself')
    end
  end
end
