# frozen_string_literal: true

RSpec.describe 'Browser tab titles' do # rubocop:disable RSpec/DescribeClass
  render_views

  def tab_title
    response.parsed_body.at_css('title').text
  end

  describe Devise::SessionsController do
    before { request.env['devise.mapping'] = Devise.mappings[:user] }

    it 'names the site once on the sign in page' do
      get :new

      expect(tab_title).to eq("Sign in | #{LandgrabService.site_title}")
    end
  end

  describe RegistrationsController do
    before { request.env['devise.mapping'] = Devise.mappings[:user] }

    it 'names the site once on the registration page' do
      get :new

      expect(tab_title).to eq("Register | #{LandgrabService.site_title}")
    end
  end

  describe TeamsController do
    it 'names the site once on a team page' do
      team = create(:team, title: 'Hedge Layers')

      get :show, params: { id: team.slug }

      expect(tab_title).to eq("Hedge Layers | #{LandgrabService.site_title}")
    end
  end
end
