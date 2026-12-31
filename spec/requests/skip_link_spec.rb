# frozen_string_literal: true

RSpec.describe 'Skip to main content link' do
  it 'comes before the navigation and leads to the main content' do
    get about_path

    link = response.parsed_body.at_css('body > a')
    expect(link.text).to eq('Skip to main content')
    expect(link.next_element.name).to eq('nav')
    expect(response.parsed_body.at_css(link['href']).name).to eq('main')
  end
end
