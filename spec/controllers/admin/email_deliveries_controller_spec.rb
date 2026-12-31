# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Admin::EmailDeliveriesController do
  render_views

  let(:admin) { create(:user, admin: true) }
  let(:freya) { create(:user, first_name: 'Freya', last_name: 'Stark') }
  let(:bran) { create(:user, first_name: 'Bran', last_name: 'Stark') }
  let(:bulletin) { create(:bulletin, subject: 'Spring news') }

  before { sign_in admin }

  describe 'GET index' do
    it 'lists deliveries with a link to what they were sent for' do
      create(:bulletin_delivery, deliverable: bulletin, user: freya, email: 'freya@example.com', subject: 'Spring news', sent_at: Time.zone.now)

      get :index

      expect(response.body).to include('Freya Stark', 'freya@example.com', 'Spring news', admin_bulletin_path(bulletin))
    end

    it 'links an invite delivery to its subscription' do
      invite = create(:redemption_invite)
      create(:redemption_invite_delivery, deliverable: invite, subject: 'A gift for you')

      get :index

      expect(response.body).to have_link('A gift for you', href: admin_subscription_path(invite.subscription))
    end

    it 'filters by user' do
      create(:bulletin_delivery, deliverable: bulletin, user: freya, email: 'freya@example.com')
      create(:bulletin_delivery, deliverable: bulletin, user: bran, email: 'bran@example.com')

      get :index, params: { user: freya.hashid }

      expect(response.body).to include('freya@example.com')
      expect(response.body).not_to include('bran@example.com')
    end

    it 'filters by status' do
      create(:bulletin_delivery, deliverable: bulletin, user: freya, email: 'sent@example.com', sent_at: Time.zone.now)
      create(:bulletin_delivery, deliverable: bulletin, user: bran, email: 'failed@example.com', failed_at: Time.zone.now)

      get :index, params: { status: 'failed' }

      expect(response.body).to include('failed@example.com')
      expect(response.body).not_to include('sent@example.com')
    end

    it 'shows deliveries for deleted users' do
      create(:bulletin_delivery, deliverable: bulletin, user: nil, email: 'gone@example.com')

      get :index

      expect(response.body).to include('Deleted user', 'gone@example.com')
    end

    it 'is for admins only' do
      sign_out admin
      sign_in freya

      get :index

      expect(response).not_to have_http_status(:ok)
    end
  end
end
