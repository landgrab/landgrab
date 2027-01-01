# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'posts/show' do # rubocop:disable RSpec/DescribeClass
  let(:post_record) { create(:post, title: 'Spring Planting') }
  let(:html) { Nokogiri::HTML5.fragment(rendered) }

  before do
    allow(LandgrabService).to receive(:attachments_enabled?).and_return(true)
    allow(view).to receive_messages(current_user: nil, user_signed_in?: false, post_og_image_url: nil)
    # The attachment only exists on Post when storage is configured at boot, so stand in for it with a URL
    hero_image = +'https://images.example.com/hero.png'
    hero_image.define_singleton_method(:attached?) { true }
    post_record.define_singleton_method(:hero_image) { hero_image }
    allow(post_record).to receive(:hero_image_dimensions).and_return({})
    assign(:post, post_record)
    assign(:viewable, true)
  end

  it 'describes the hero image with the post title for screen readers' do
    render

    expect(html.at_css('img.img-fluid')['alt']).to eq 'Spring Planting'
  end
end
