# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'posts/show' do # rubocop:disable RSpec/DescribeClass
  let(:post_record) { create(:post, title: 'Spring Planting') }
  let(:html) { Nokogiri::HTML5.fragment(rendered) }

  before do
    allow(LandgrabService).to receive(:attachments_enabled?).and_return(true)
    allow(view).to receive_messages(current_user: nil, user_signed_in?: false)
    post_record.hero_image.attach(io: file_fixture('images/pixel.png').open, filename: 'pixel.png', content_type: 'image/png')
    assign(:post, post_record)
    assign(:viewable, true)
  end

  it 'describes the hero image with the post title for screen readers' do
    render

    expect(html.at_css('img.img-fluid')['alt']).to eq 'Spring Planting'
  end
end
