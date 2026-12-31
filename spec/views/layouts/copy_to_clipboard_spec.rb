# frozen_string_literal: true

RSpec.describe 'layouts/_copy_to_clipboard' do # rubocop:disable RSpec/DescribeClass
  it 'names the field after what its button copies' do
    render partial: 'layouts/copy_to_clipboard', locals: { copytext: 'https://example.com', copycta: 'Copy referral link' }

    expect(Nokogiri::HTML.fragment(rendered).at_css('input')['aria-label']).to eq 'Referral link'
  end
end
