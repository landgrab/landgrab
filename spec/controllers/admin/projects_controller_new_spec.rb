# frozen_string_literal: true

RSpec.describe Admin::ProjectsController do
  render_views

  before { sign_in(create(:user, admin: true), scope: :user) }

  describe 'GET new' do
    it_behaves_like 'a new form with Markdown editors', {
      'project_description' => 'full',
      'project_welcome_text' => 'full',
      'project_subscriber_benefits' => 'full',
      'project_subscription_confirmation_body' => 'email',
      'project_tile_reminder_body' => 'email',
      'project_redemption_reminder_body' => 'email'
    }
  end
end
