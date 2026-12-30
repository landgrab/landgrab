# frozen_string_literal: true

require 'rails_helper'

# Posts only have images where uploads are configured, which is decided as the class loads
RSpec.describe 'admin/posts/_details', skip: (LandgrabService.attachments_enabled? ? false : 'attachments are not configured') do # rubocop:disable RSpec/DescribeClass
  it 'shows thumbnails of the other images, linking to the originals' do
    record = create(:post)
    record.images.attach(io: file_fixture('images/pixel.png').open, filename: 'pixel.png', content_type: 'image/png')

    render partial: 'admin/posts/details', locals: { post: record }

    link = Nokogiri::HTML.fragment(rendered).at_xpath(".//img[@alt='pixel.png']/..")
    expect([link['href'].include?('/blobs/'), link.at_css('img')['src'].include?('/representations/')]).to eq([true, true])
  end
end
