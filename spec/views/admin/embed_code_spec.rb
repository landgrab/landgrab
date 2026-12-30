# frozen_string_literal: true

RSpec.describe 'admin/shared/_embed_code' do # rubocop:disable RSpec/DescribeClass
  it 'offers an iframe for the address to copy' do
    render 'admin/shared/embed_code', url: 'https://example.com/plots/abc/embed?legend=1'

    expect(Nokogiri::HTML5.fragment(rendered).at_css('input')['value'])
      .to eq('<iframe width="100%" height="500px" src="https://example.com/plots/abc/embed?legend=1"></iframe>')
  end
end
