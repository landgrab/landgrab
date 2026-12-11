# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Admin::EmailDeliveriesController do
  render_views

  before { sign_in create(:user, admin: true) }

  describe 'admin navbar' do
    let(:nav) { Capybara.string(response.body).find('#adminNavbarSupportedContent') }
    let(:groups) do
      nav.all('li.dropdown').to_h do |group|
        [group.find('a.dropdown-toggle').text.strip, group.all('.dropdown-item').map { |link| link.text.strip }]
      end
    end

    let(:expected_groups) do
      {
        'Land' => %w[Projects Plots Tiles],
        'Updates' => ['Posts', 'Bulletins', 'Comments', 'Post Views', 'Email Deliveries'],
        'Prices & Payments' => ['Subscriptions', 'Prices', 'Promo Codes', 'Redemption Invites'],
        'People' => %w[Users Teams]
      }
    end

    before { get :index }

    it 'groups pages under Land, Updates, Prices & Payments and People' do
      expect(groups).to eq(expected_groups)
    end

    it 'highlights the group containing the current page' do
      expect(nav).to have_css('a.dropdown-toggle.active', text: 'Updates')
      expect(nav).to have_css('a.dropdown-toggle.active', count: 1)
    end
  end
end
