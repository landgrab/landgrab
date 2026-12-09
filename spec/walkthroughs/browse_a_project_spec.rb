# frozen_string_literal: true

RSpec.describe 'Browse a project and find a tile' do
  let!(:project) { create(:project, title: 'Hedgerow Revival', public: true) }
  let!(:plot) { create(:plot, project:, title: 'Meadow Edge') }
  let!(:tiles) { %w[apple.mango.plum river.stone.moss].map { |w3w| create(:tile, plot:, w3w:) } }

  it 'takes a visitor from the project page to a tile' do
    visit project_path(project)
    expect(page).to have_content('Project: Hedgerow Revival')
    capture 'project page'

    visit explore_project_path(project)
    expect(page).to have_content('Explore Hedgerow Revival')
    expect(page).to have_css('.leaflet-container')
    capture 'explore the map'

    click_on 'search for a tile by name'
    fill_in 'filterInput', with: 'river'
    expect(page).to have_link('river.stone.moss')
    capture 'search for a tile'

    click_on 'river.stone.moss'
    expect(page).to have_content('river.stone.moss')
    capture 'tile page'
  end
end
