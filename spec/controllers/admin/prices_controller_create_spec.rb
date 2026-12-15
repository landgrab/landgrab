# frozen_string_literal: true

RSpec.describe Admin::PricesController do
  before { sign_in(create(:user, admin: true), scope: :user) }

  describe 'POST create with invalid params' do
    it 're-renders the form with an unprocessable status and creates nothing' do
      expect do
        post :create, params: { price: { title: '', amount_display: '', stripe_id: 'bad', project_id: create(:project).id } }
      end.not_to change(Price, :count)

      expect(response).to have_http_status(:unprocessable_content)
    end
  end
end
