# frozen_string_literal: true

RSpec.describe Admin::UsersController do
  render_views

  describe 'GET show' do
    let(:admin) { create(:user, admin: true) }
    let(:user) { create(:user) }

    before { sign_in(admin, scope: :user) }

    it "lists the user's auth identities" do
      create(:auth_identity, user:, provider: 'google_oauth2')

      get(:show, params: { id: user.hashid })

      expect(response.body).to match(/Auth Identities:.*Google \(connected/m)
    end

    it 'shows a dash when the user has none' do
      get(:show, params: { id: user.hashid })

      expect(response.body).to match(%r{Auth Identities:</strong>\s*-\s*</p>})
    end

    it 'says when the user has unsubscribed from project update emails' do
      user.update!(bulletin_emails: false)

      get(:show, params: { id: user.hashid })

      expect(response.body).to match(%r{Project update emails:</strong>\s*Unsubscribed})
    end

    describe 'trial referral link' do
      let(:price) { create(:price, project: create(:project, public: true)) }
      let(:promo_code) { create(:promo_code, :free_trial, code: 'FREETRIAL') }
      let(:link) { "/checkout/checkout?code=FREETRIAL&price=#{price.hashid}&referrer=#{user.referral_token}" }

      before do
        price
        promo_code
      end

      it 'offers prices and free-trial codes to choose from, with no link yet' do
        get(:show, params: { id: user.hashid })

        expect(response.body).to include('Trial referral link')
        expect(response.body).to include(price.title)
        expect(response.body).to include('FREETRIAL (14 days)')
        expect(response.body).not_to include('Copy trial referral link')
      end

      it 'does not offer discount codes or prices of private projects' do
        create(:promo_code, code: 'DISCOUNT')
        private_price = create(:price, title: 'Private price', project: create(:project, public: false))

        get(:show, params: { id: user.hashid })

        expect(response.body).not_to include('DISCOUNT')
        expect(response.body).not_to include(private_price.title)
      end

      it 'generates a copyable link carrying the price, code and the user as referrer' do
        get(:show, params: { id: user.hashid, trial_price: price.hashid, trial_code: 'FREETRIAL' })

        expect(response.body).to include('Copy trial referral link')
        expect(response.body).to include(CGI.escapeHTML("http://test.host#{link}"))
      end

      it 'asks for both when one is missing' do
        get(:show, params: { id: user.hashid, trial_price: price.hashid })

        expect(response.body).to include('Choose both a price and a free trial code.')
      end
    end
  end
end
