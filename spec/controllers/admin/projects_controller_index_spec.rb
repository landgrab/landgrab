# frozen_string_literal: true

RSpec.describe Admin::ProjectsController do
  render_views

  before do
    sign_in(create(:user, admin: true), scope: :user)
    Project.destroy_all
  end

  describe 'GET index' do
    def description_cell
      response.parsed_body.css('tbody td')[1].text.strip
    end

    it 'shows a short description in full, without an ellipsis' do
      create(:project, description: 'Planting new hedgerows.')

      get :index

      expect(description_cell).to eq 'Planting new hedgerows.'
    end

    it 'shows the words of a Markdown description without its syntax' do
      create(:project, description: "## Why?\n\nHedges give **shelter** to [birds](https://example.com).")

      get :index

      expect(description_cell).to eq 'Why? Hedges give shelter to birds.'
    end

    it 'truncates a long description' do
      create(:project, description: 'hedge ' * 40)

      get :index

      expect(description_cell).to end_with('...')
      expect(description_cell.length).to eq 80
    end

    it 'leaves the cell empty when there is no description' do
      create(:project, description: nil)

      get :index

      expect(description_cell).to be_empty
    end
  end

  describe 'GET index with none' do
    it_behaves_like 'an admin index with a single empty state', 'No projects found'

    it 'does not render an empty table' do
      get(:index)

      expect(response.body).not_to include('<table')
    end
  end

  describe 'GET index plot counts' do
    def queries_for_index
      get :index # the first request also loads the signed-in admin
      count = 0
      counter = ->(*, payload) { count += 1 unless payload[:cached] || payload[:name] == 'SCHEMA' }
      ActiveSupport::Notifications.subscribed(counter, 'sql.active_record') { get :index }
      count
    end

    def plot_counts
      response.parsed_body.css('tbody tr').map { |row| row.css('td')[5].text.strip }
    end

    it 'counts each project\'s plots without a query per project' do
      create(:plot, project: create(:project))
      queries_for_one = queries_for_index
      create(:project)

      expect(queries_for_index).to eq queries_for_one
      expect(plot_counts).to eq %w[0 1]
    end
  end

  describe 'GET index as CSV with an uploaded image' do
    before { allow(LandgrabService).to receive(:attachments_enabled?).and_return(true) }

    it 'links to the stored image' do
      create(:project, hero_image: Rack::Test::UploadedFile.new(file_fixture('images/pixel.png'), 'image/png'))

      get :index, format: :csv

      expect(CSV.parse(response.body, headers: true).first['Hero Image URL']).to end_with('/pixel.png')
    end
  end
end
