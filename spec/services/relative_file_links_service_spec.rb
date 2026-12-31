# frozen_string_literal: true

require 'rails_helper'

RSpec.describe RelativeFileLinksService do
  let(:blob) do
    ActiveStorage::Blob.create_and_upload!(
      io: file_fixture('images/pixel.png').open, filename: 'pixel.png', content_type: 'image/png'
    )
  end
  let(:path) { "/rails/active_storage/blobs/redirect/#{blob.signed_id}/pixel.png" }
  let(:post) { create(:post, body:) }
  let(:body) { "![A tree](https://old.example.com#{path})" }

  def apply
    post
    described_class.call(apply: true)
    post.reload.body
  end

  it 'makes a link to an uploaded file relative' do
    expect(apply).to eq "![A tree](#{path})"
  end

  context 'with raw HTML and a reference link' do
    let(:body) { "<img src=\"http://example.com#{path}\">\n\n[tree]: https://example.com#{path}" }

    it 'makes both relative' do
      expect(apply).to eq "<img src=\"#{path}\">\n\n[tree]: #{path}"
    end
  end

  context 'with a proxy link' do
    let(:body) { "[Tree](https://example.com#{path.sub('/redirect/', '/proxy/')})" }

    it 'saves it in the redirect form' do
      expect(apply).to eq "[Tree](#{path})"
    end
  end

  context 'with a file this app does not recognise' do
    let(:body) { '![A tree](https://example.org/rails/active_storage/blobs/redirect/abc--123/tree.jpg)' }

    it 'leaves the link alone' do
      expect(apply).to eq body
    end
  end

  context 'with a bare address' do
    let(:body) { "See https://example.com#{path}" }

    it 'leaves it alone, so that it stays a link' do
      expect(apply).to eq body
    end
  end

  it 'lists the changes without saving them unless told to apply them' do
    post

    changes = described_class.call(apply: false)

    expect(changes.map(&:label)).to eq ["Post #{post.id} body"]
    expect(post.reload.body).to eq body
  end

  it 'covers project email copy' do
    project = create(:project, welcome_text: body)

    described_class.call(apply: true)

    expect(project.reload.welcome_text).to eq "![A tree](#{path})"
  end
end
