# frozen_string_literal: true

RSpec.describe Admin::PlotsController do
  render_views

  before { sign_in(create(:user, admin: true), scope: :user) }

  describe 'GET new' do
    it_behaves_like 'a new form with Markdown editors', { 'plot_description' => 'full' }
  end
end
