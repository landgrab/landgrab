# frozen_string_literal: true

RSpec.describe SignUpJourney do
  subject(:journey) { described_class.from_location(location) }

  let(:routes) { Rails.application.routes.url_helpers }

  shared_examples 'a direct journey' do
    it 'is direct, not invited' do
      expect(journey).to have_attributes(kind: :direct, invited?: false, project: nil, sender_name: nil)
    end
  end

  context 'when there is no stored location' do
    let(:location) { nil }

    it_behaves_like 'a direct journey'
  end

  context 'when the stored location is an ordinary page' do
    let(:location) { '/projects' }

    it_behaves_like 'a direct journey'
  end

  context 'when the stored location is not a valid URI' do
    let(:location) { 'http://[bad' }

    it_behaves_like 'a direct journey'
  end

  context 'when the stored location is a redemption invite link' do
    let(:subscriber) { create(:user, first_name: 'Janine') }
    let(:subscription) { create(:subscription, subscriber:) }
    let(:invite) { create(:redemption_invite, subscription:) }
    let(:token) { invite.token }
    let(:location) { routes.redeem_redemption_invite_path(invite, token:) }

    it 'is an invited gift journey naming the giver and the project' do
      expect(journey).to have_attributes(kind: :gift, invited?: true, sender_name: 'Janine', project: subscription.project)
    end

    context 'when the token is wrong' do
      let(:token) { 'wrong' }

      it_behaves_like 'a direct journey'
    end

    context 'when the invite does not exist' do
      let(:location) { '/invites/doesnotexist/redeem/sometoken' }

      it_behaves_like 'a direct journey'
    end

    context 'when the subscriber has no first name' do
      let(:subscriber) { create(:user, first_name: nil, email: 'giver@example.com') }

      it 'falls back to the subscriber display name' do
        expect(journey.sender_name).to eq 'giver'
      end
    end

    context 'when the subscription has no subscriber' do
      let(:subscriber) { nil }

      it 'is still a gift journey, without a giver' do
        expect(journey).to have_attributes(kind: :gift, sender_name: nil, project: subscription.project)
      end
    end
  end

  context 'when the stored location is a free-trial checkout link' do
    let(:price) { create(:price) }
    let(:promo_code) { create(:promo_code, :free_trial) }
    let(:location) { routes.checkout_checkout_path(price: price.hashid, code: promo_code.code) }

    it 'is an invited trial journey for the price’s project' do
      expect(journey).to have_attributes(kind: :trial, invited?: true, project: price.project, sender_name: nil)
    end

    context 'when the link names a tile and no price' do
      let(:tile) { create(:tile) }
      let(:location) { routes.checkout_checkout_path(tile: tile.hashid, code: promo_code.code) }

      it 'uses the tile’s project' do
        expect(journey.project).to eq tile.project
      end
    end

    context 'when the link names a project and no price' do
      let(:project) { create(:project) }
      let(:location) { routes.checkout_checkout_path(project: project.to_param, code: promo_code.code) }

      it 'uses that project' do
        expect(journey.project).to eq project
      end
    end

    context 'when the link has no project information' do
      let(:location) { routes.checkout_checkout_path(code: promo_code.code) }

      it 'is still a trial journey, without a project' do
        expect(journey).to have_attributes(kind: :trial, project: nil)
      end
    end
  end

  context 'when the stored location is a trial referral link' do
    let(:price) { create(:price) }
    let(:promo_code) { create(:promo_code, :free_trial) }
    let(:referrer) { create(:user, first_name: 'Janine') }
    let(:referrer_token) { referrer.referral_token }
    let(:code) { promo_code.code }
    let(:location) { routes.checkout_checkout_path(price: price.hashid, code:, referrer: referrer_token) }

    it 'is an invited trial referral journey naming the referrer and the price’s project' do
      expect(journey).to have_attributes(kind: :trial_referral, invited?: true, sender_name: 'Janine', project: price.project, warnings: [])
    end

    context 'when the referrer is unknown' do
      let(:referrer_token) { 'doesnotexist' }

      it 'is still a trial journey, with a warning' do
        expect(journey).to have_attributes(kind: :trial, sender_name: nil, project: price.project)
        expect(journey.warnings).to contain_exactly(/couldn't tell who sent this link/)
      end
    end

    context 'when the code is not a free trial' do
      let(:promo_code) { create(:promo_code) }

      it 'is only a referral, with a warning' do
        expect(journey).to have_attributes(kind: :referral, sender_name: 'Janine')
        expect(journey.warnings).to contain_exactly(/doesn't include a free trial/)
      end
    end

    context 'when the code is unknown' do
      let(:code) { 'NOPE' }

      it 'is only a referral, with a warning' do
        expect(journey).to have_attributes(kind: :referral, sender_name: 'Janine')
        expect(journey.warnings).to contain_exactly(/doesn't include a free trial/)
      end
    end
  end

  context 'when the stored location is a checkout link with a discount code' do
    let(:price) { create(:price) }
    let(:promo_code) { create(:promo_code) }
    let(:location) { routes.checkout_checkout_path(price: price.hashid, code: promo_code.code) }

    it_behaves_like 'a direct journey'
  end

  context 'when the stored location is a checkout link with no code' do
    let(:price) { create(:price) }
    let(:location) { routes.checkout_checkout_path(price: price.hashid) }

    it_behaves_like 'a direct journey'
  end

  context 'when the stored location is a checkout link with an unknown code' do
    let(:price) { create(:price) }
    let(:location) { routes.checkout_checkout_path(price: price.hashid, code: 'NOPE') }

    it_behaves_like 'a direct journey'
  end

  context 'when the stored location is a referral link' do
    let(:referrer) { create(:user, first_name: 'Sam') }
    let(:location) { routes.referral_path(referral_token: referrer.referral_token) }

    it 'is an invited referral journey naming the referrer' do
      expect(journey).to have_attributes(kind: :referral, invited?: true, sender_name: 'Sam', project: nil)
    end

    context 'when the referral token matches no user' do
      let(:location) { routes.referral_path(referral_token: 'doesnotexist') }

      it_behaves_like 'a direct journey'
    end
  end
end
