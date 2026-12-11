# frozen_string_literal: true

RSpec.describe EmailDeliveryJob do
  include ActiveSupport::Testing::TimeHelpers

  subject(:perform) { described_class.perform_now(delivery) }

  let(:user) { create(:user, email: 'freya@example.com') }
  let(:bulletin) { create(:bulletin) }
  let(:delivery) { create(:bulletin_delivery, deliverable: bulletin, user:) }

  before { ActionMailer::Base.deliveries.clear }

  it 'sends the bulletin email to the user' do
    perform

    expect(ActionMailer::Base.deliveries.map(&:to)).to eq [['freya@example.com']]
  end

  it 'records when it was sent, where and with what subject' do
    freeze_time do
      perform

      expect(delivery.reload).to have_attributes(sent_at: Time.zone.now, email: 'freya@example.com', subject: bulletin.subject, failed_at: nil)
    end
  end

  it 'sends to the address the user has now, and records that one' do
    delivery
    user.update!(email: 'new@example.com')

    perform

    expect(ActionMailer::Base.deliveries.last.to).to eq ['new@example.com']
    expect(delivery.reload.email).to eq 'new@example.com'
  end

  it 'does not send twice' do
    perform

    expect { described_class.perform_now(delivery) }.not_to(change { ActionMailer::Base.deliveries.count })
  end

  it 'does not send to a user who unsubscribed since the bulletin was confirmed' do
    user.update!(bulletin_emails: false)

    expect { perform }.not_to(change { ActionMailer::Base.deliveries.count })
    expect(delivery.reload).to have_attributes(sent_at: nil, error: 'The user unsubscribed before this was sent')
    expect(delivery).to be_failed
  end

  it 'records a failure when the user has been deleted' do
    delivery.update!(user: nil)

    perform

    expect(delivery.reload.error).to eq 'The user no longer exists'
  end

  context 'when sending fails' do
    before { allow_any_instance_of(ActionMailer::MessageDelivery).to receive(:deliver_now).and_raise(Net::ReadTimeout) } # rubocop:disable RSpec/AnyInstance

    it 'records the failure instead of raising' do
      expect { perform }.not_to raise_error

      expect(delivery.reload).to have_attributes(sent_at: nil, error: 'Net::ReadTimeout: Net::ReadTimeout')
      expect(delivery).to be_failed
    end
  end

  context 'with a redemption invite' do
    let(:subscription) { create(:subscription, subscriber: create(:user)) }
    let(:invite) { create(:redemption_invite, subscription:, recipient_email: 'gift@example.com') }
    let(:delivery) { create(:redemption_invite_delivery, deliverable: invite, email: 'gift@example.com') }

    it 'sends the invite to the recipient, who is not a user, and records the subject' do
      perform

      expect(ActionMailer::Base.deliveries.last.to).to eq ['gift@example.com']
      expect(delivery.reload).to have_attributes(user_id: nil, email: 'gift@example.com', failed_at: nil)
      expect(delivery.subject).to include('a gift to you')
      expect(delivery.sent_at).to be_present
    end

    it 'does not send if the invite was sent to a different email since, and says why' do
      invite.update!(recipient_email: 'other@example.com')

      expect { perform }.not_to(change { ActionMailer::Base.deliveries.count })
      expect(delivery.reload).to have_attributes(error: 'The invite has since been sent to a different email')
      expect(delivery).to be_failed
    end
  end

  context 'with a tile reminder' do
    let(:project) { create(:project, tile_reminder_subject: 'Pick a tile', tile_reminder_body: 'Come and choose one') }
    let(:subscription) { create(:subscription, project:, redeemer: user) }
    let(:delivery) { create(:tile_reminder_delivery, deliverable: subscription, user:) }

    it 'sends the reminder and records the subject' do
      perform

      expect(ActionMailer::Base.deliveries.map(&:subject)).to eq ['Pick a tile']
      expect(delivery.reload).to have_attributes(email: 'freya@example.com', subject: 'Pick a tile', failed_at: nil)
      expect(delivery.sent_at).to be_present
    end

    it 'does not send once a tile has been chosen, and says why' do
      subscription.update!(tile: create(:tile))

      expect { perform }.not_to(change { ActionMailer::Base.deliveries.count })
      expect(delivery.reload).to have_attributes(error: 'A tile has already been chosen')
      expect(delivery).to be_failed
    end
  end

  context 'with a redemption reminder' do
    let(:project) do
      create(:project, redemption_reminder_subject: 'Redeem your tile', redemption_reminder_body: 'Redeem it or gift it')
    end
    let(:subscription) { create(:subscription, project:, subscriber: user, redeemer: nil) }
    let(:delivery) { create(:redemption_reminder_delivery, deliverable: subscription, user:) }

    it 'sends the reminder and records the subject' do
      perform

      expect(ActionMailer::Base.deliveries.map(&:subject)).to eq ['Redeem your tile']
      expect(delivery.reload).to have_attributes(email: 'freya@example.com', subject: 'Redeem your tile', failed_at: nil)
      expect(delivery.sent_at).to be_present
    end

    it 'does not send once the subscription has been redeemed, and says why' do
      subscription.update!(redeemer: create(:user))

      expect { perform }.not_to(change { ActionMailer::Base.deliveries.count })
      expect(delivery.reload).to have_attributes(error: 'The subscription has already been redeemed')
      expect(delivery).to be_failed
    end
  end
end
