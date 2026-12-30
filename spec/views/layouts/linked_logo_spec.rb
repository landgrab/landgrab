# frozen_string_literal: true

RSpec.describe 'layouts/_linked_logo' do # rubocop:disable RSpec/DescribeClass
  def logo_link(project)
    render 'layouts/linked_logo', record: project
    Nokogiri::HTML5.fragment(rendered).at_css('a')
  end

  it 'links the logo to the website' do
    expect(logo_link(build(:project, website: 'https://example.com'))['href']).to eq('https://example.com')
  end

  it 'shows the logo without a link when there is no website' do
    expect(logo_link(build(:project))).to be_nil
    expect(rendered).to include('Test Project logo')
  end
end
