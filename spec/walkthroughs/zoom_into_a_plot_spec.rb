# frozen_string_literal: true

RSpec.describe 'Zoom into a plot on the project map' do
  let!(:project) { create(:project, title: 'Hedgerow Revival', public: true) }

  before do
    { 'Meadow Edge' => -0.02, 'Oak Corner' => -0.017 }.each do |title, lng|
      plot = create(:plot, project:, title:, polygon: "POLYGON ((#{lng} 51.515, #{lng + 0.001} 51.515, #{lng + 0.001} 51.516, #{lng} 51.516, #{lng} 51.515))")
      create(:tile, plot:, southwest: "POINT(#{lng + 0.0004} 51.5154)", northeast: "POINT(#{lng + 0.0005} 51.5155)")
    end
  end

  def click_plot(title)
    page.driver.with_playwright_page do |browser|
      label = browser.locator('.leaflet-tooltip', hasText: title)
      label.scroll_into_view_if_needed
      box = label.bounding_box
      browser.mouse.click(box['x'] + (box['width'] / 2), box['y'] + (box['height'] / 2))
    end
  end

  def zoom_out
    3.times do
      find('.leaflet-control-zoom-out').click
      sleep 0.5
    end
  end

  it 'fetches the tiles once, keeping the outline if that fails' do
    requests = []
    failing = true
    page.driver.with_playwright_page do |browser|
      browser.route(/map_tiles/, lambda { |route, request|
        requests << request.url
        failing ? route.fulfill(status: 500, body: '') : route.fallback
      })
    end

    visit project_path(project)
    expect(page).to have_css('.leaflet-tooltip', count: 2)
    capture 'plot outlines'
    expect(requests).to be_empty

    click_plot('Meadow Edge')
    sleep 1
    expect(requests.size).to eq(1)
    expect(page).to have_css('.leaflet-tooltip', text: 'Meadow Edge')

    # Clicking the outline again retries
    failing = false
    click_plot('Meadow Edge')
    expect(page).to have_no_css('.leaflet-tooltip', text: 'Meadow Edge')
    expect(page).to have_css('path.leaflet-interactive[fill="#518c3c"][fill-opacity="0.8"]', count: 1)
    expect(requests.size).to eq(2)
    capture 'zoomed into a plot'

    zoom_out
    expect(page).to have_css('.leaflet-tooltip', count: 2)

    click_plot('Meadow Edge')
    expect(page).to have_no_css('.leaflet-tooltip', text: 'Meadow Edge')
    expect(requests.size).to eq(2)
  end

  it "fetches a lone plot's tiles straight away" do
    Plot.find_by!(title: 'Oak Corner').tiles.destroy_all

    visit project_path(project)
    expect(page).to have_css('path.leaflet-interactive[fill="#518c3c"][fill-opacity="0.8"]', count: 1)
    expect(page).to have_no_css('.leaflet-tooltip')
  end

  it "shows a plot's outline on its page until its tiles arrive" do
    plot = Plot.find_by!(title: 'Meadow Edge')
    failing = true
    page.driver.with_playwright_page do |browser|
      browser.route(/map_tiles/, ->(route, _) { failing ? route.fulfill(status: 500, body: '') : route.fallback })
    end

    visit plot_path(plot)
    expect(page).to have_css('path.leaflet-interactive[stroke="#00322f"]')
    expect(page).to have_no_css('path.leaflet-interactive[fill-opacity="0.8"]')

    failing = false
    find('.leaflet-control-zoom-out').click
    expect(page).to have_css('path.leaflet-interactive[fill="#518c3c"][fill-opacity="0.8"]', count: 1)
    expect(page).to have_no_css('path.leaflet-interactive[stroke="#00322f"]')
  end
end
