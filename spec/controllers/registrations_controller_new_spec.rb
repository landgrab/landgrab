# frozen_string_literal: true

RSpec.describe RegistrationsController do
  render_views

  before { request.env['devise.mapping'] = Devise.mappings[:user] }

  describe 'GET registrations#new' do
    let(:project) { create(:project, title: 'Wild Mosaic', subscriber_benefits: 'Benefits of **Wild Mosaic**') }
    let(:why_register) { 'Create an account so your tile is saved to you.' }

    def stored_location(path)
      session['user_return_to'] = path
    end

    context 'with invite details in the link' do
      before { get :new, params: { first_name: 'Sam', email: 'sam@example.com' } }

      it 'pre-fills the first name and email' do
        form = response.parsed_body
        expect(form.at_css('#user_first_name')['value']).to eq('Sam')
        expect(form.at_css('#user_email')['value']).to eq('sam@example.com')
      end
    end

    context 'with no stored location' do
      before { get :new }

      it 'shows the plain registration page' do
        expect(response.body).to include('Register for')
        expect(response.body).not_to include(why_register)
      end
    end

    context 'when the stored location is a redemption invite link' do
      let(:subscription) { create(:subscription, project:, subscriber: create(:user, first_name: 'Janine')) }
      let(:invite) { create(:redemption_invite, subscription:) }

      before do
        stored_location(redeem_redemption_invite_path(invite, token: invite.token))
        get :new
      end

      it 'presents it as a gift from the giver, in the invited project' do
        expect(response.body).to include('A gift from Janine')
        expect(response.body).to include(why_register)
        expect(response.body).to include('Benefits of <strong>Wild Mosaic</strong>')
      end

      it 'no longer shows the generic registration heading' do
        expect(response.body).not_to include('Register for')
      end
    end

    context 'when the stored location is a trial referral link' do
      let(:price) { create(:price, project:) }
      let(:promo_code) { create(:promo_code, :free_trial) }
      let(:referrer) { create(:user, first_name: 'Janine') }
      let(:referrer_token) { referrer.referral_token }

      before do
        stored_location(checkout_checkout_path(price: price.hashid, code: promo_code.code, referrer: referrer_token))
        get :new
      end

      it 'presents it as a free trial from the referrer' do
        expect(response.body).to include('Free trial from Janine – no card needed')
        expect(response.body).to include('Benefits of <strong>Wild Mosaic</strong>')
      end
    end

    context 'when the stored location is a trial referral link from an unknown referrer' do
      let(:price) { create(:price, project:) }
      let(:promo_code) { create(:promo_code, :free_trial) }

      before do
        stored_location(checkout_checkout_path(price: price.hashid, code: promo_code.code, referrer: 'doesnotexist'))
        get :new
      end

      it 'warns, but still offers the free trial' do
        expect(response.body).to include('alert-warning')
        expect(response.body).to include('We couldn&#39;t tell who sent this link')
        expect(response.body).to include('You&#39;ve been given a free trial')
      end
    end

    context 'when the stored location is a redemption invite link from an unknown subscriber' do
      let(:subscription) { create(:subscription, project:, subscriber: nil) }
      let(:invite) { create(:redemption_invite, subscription:) }

      before do
        stored_location(redeem_redemption_invite_path(invite, token: invite.token))
        get :new
      end

      it 'says it is a gift without naming anyone' do
        expect(response.body).to include('This is a gift')
      end
    end

    context 'when the stored location is a free-trial checkout link' do
      let(:price) { create(:price, project:) }
      let(:promo_code) { create(:promo_code, :free_trial) }

      before do
        stored_location(checkout_checkout_path(price: price.hashid, code: promo_code.code))
        get :new
      end

      it 'offers a free trial of the project, with no card needed' do
        expect(response.body).to include('You&#39;ve been given a free trial of Wild Mosaic – no card needed')
        expect(response.body).to include(why_register)
        expect(response.body).to include('Benefits of <strong>Wild Mosaic</strong>')
      end
    end

    context 'when the stored location is a free-trial checkout link with no project' do
      let(:promo_code) { create(:promo_code, :free_trial) }

      before do
        stored_location(checkout_checkout_path(code: promo_code.code))
        get :new
      end

      it 'offers a free trial without naming a project' do
        expect(response.body).to include('You&#39;ve been given a free trial – no card needed')
      end
    end

    context 'when the stored location is a referral link' do
      let(:referrer) { create(:user, first_name: 'Sam') }

      before do
        stored_location(referral_path(referral_token: referrer.referral_token))
        get :new
      end

      it 'says who invited them' do
        expect(response.body).to include('Sam has invited you to')
        expect(response.body).to include(why_register)
      end
    end

    context 'when a failed registration re-renders the page' do
      let(:invite) { create(:redemption_invite, subscription: create(:subscription, subscriber: create(:user, first_name: 'Janine'))) }

      before do
        stored_location(redeem_redemption_invite_path(invite, token: invite.token))
        post :create, params: { user: { email: 'not-an-email', password: 'password', password_confirmation: 'password' } }
      end

      it 'keeps the gift presentation' do
        expect(response.body).to include('A gift from Janine')
      end
    end
  end

  describe 'GET registrations#new when some projects are not public' do
    it 'does not promote a private project to a visitor who was not invited to it' do
      create(:project, title: 'Unlisted Pilot', public: false, subscriber_benefits: 'Benefits of the unlisted pilot')

      get :new

      expect(response.body).not_to include('Unlisted Pilot', 'Benefits of the unlisted pilot')
    end

    it 'promotes a public project' do
      create(:project, public: true, subscriber_benefits: 'Benefits of the public one')

      get :new

      expect(response.body).to include('Benefits of the public one')
    end
  end

  describe 'GET registrations#new password field' do
    it 'has the browser check the length of the new password' do
      get :new

      password_field = response.parsed_body.at_css('input#user_password')
      expect(password_field['minlength']).to eq Devise.password_length.min.to_s
    end
  end
end
