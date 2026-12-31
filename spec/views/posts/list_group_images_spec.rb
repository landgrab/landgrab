# frozen_string_literal: true

require 'rails_helper'

# Posts only have images where uploads are configured, which is decided as the class loads
RSpec.describe 'posts/_list_group images', skip: (LandgrabService.attachments_enabled? ? false : 'attachments are not configured') do # rubocop:disable RSpec/DescribeClass
  before do
    allow(view).to receive_messages(current_user: nil, user_signed_in?: false)
    create_list(:post, 2, published_at: 1.day.ago).each do |post|
      post.hero_image.attach(io: file_fixture('images/pixel.png').open, filename: 'pixel.png', content_type: 'image/png')
    end
  end

  let(:queries) { [] }
  let(:record) { ->(*, payload) { queries << payload[:sql] if payload[:sql].start_with?('SELECT "active_storage_blobs"') } }

  it 'loads the image files in one query, however many posts are listed' do
    ActiveSupport::Notifications.subscribed(record, 'sql.active_record') do
      render partial: 'posts/list_group', locals: { posts: Post.published.order(published_at: :desc) }
    end

    expect(queries.size).to eq(1)
  end
end
