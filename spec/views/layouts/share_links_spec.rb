# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'layouts/share_links' do # rubocop:disable RSpec/DescribeClass
  let(:href) { Nokogiri::HTML.fragment(rendered).at_css('a')['href'] }
  let(:message) { 'Hi & welcome; join #1: https://example.com/r?token=abc&x=1' }

  it 'url-encodes the WhatsApp message' do
    render partial: 'layouts/share_links/whatsapp', locals: { text: message }

    expect(Rack::Utils.parse_query(URI(href).query)).to eq('text' => message)
  end

  it 'url-encodes the email subject and body' do
    render partial: 'layouts/share_links/email', locals: { subject: 'Tom & Jerry', body: message }

    expect(Rack::Utils.parse_query(URI(href).opaque.delete_prefix('?'))).to eq('subject' => 'Tom & Jerry', 'body' => message)
  end
end
