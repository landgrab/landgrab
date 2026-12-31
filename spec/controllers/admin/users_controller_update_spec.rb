# frozen_string_literal: true

RSpec.describe Admin::UsersController do
  render_views

  let(:user) { create(:user, first_name: 'Before') }

  before { sign_in(create(:user, admin: true), scope: :user) }

  describe 'PATCH update with an unknown referrer' do
    before { patch :update, params: { id: user.hashid, user: { first_name: 'After', referrer_id: 'NOPE' } } }

    it 'does not save the other changes' do
      expect(user.reload.first_name).to eq('Before')
    end

    it 'keeps the other changes on the form' do
      expect(response.parsed_body.at_css('input#user_first_name')['value']).to eq('After')
    end

    it 'explains the problem' do
      expect(response.body).to include('Referrer not found: NOPE')
    end
  end

  describe 'PATCH update with a valid referrer' do
    it 'saves the referrer and the other changes' do
      referrer = create(:user)

      patch :update, params: { id: user.hashid, user: { first_name: 'After', referrer_id: referrer.hashid } }

      expect(user.reload).to have_attributes(first_name: 'After', referrer: referrer)
    end
  end
end
