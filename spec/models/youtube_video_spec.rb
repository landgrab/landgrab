# frozen_string_literal: true

require 'rails_helper'

RSpec.describe YoutubeVideo do
  describe '.from_url' do
    %w[
      https://www.youtube.com/watch?v=abc-123_XY
      https://youtube.com/watch?v=abc-123_XY
      https://m.youtube.com/watch?v=abc-123_XY
      https://www.youtube.com/watch?feature=share&v=abc-123_XY
      https://www.youtube.com/watch?v=abc-123_XY&t=42s
      https://www.youtube.com/embed/abc-123_XY
      https://www.youtube.com/v/abc-123_XY
      https://youtube.com/shorts/abc-123_XY
      https://www.youtube.com/live/abc-123_XY?si=Ab_12-cd
      https://youtu.be/abc-123_XY
      https://youtu.be/abc-123_XY?t=42
      http://youtu.be/abc-123_XY
      youtu.be/abc-123_XY
    ].each do |url|
      it "finds the video ID in #{url}" do
        expect(described_class.from_url(url).id).to eq 'abc-123_XY'
      end
    end

    [
      'https://example.com/watch?v=abc-123_XY',
      'https://www.youtube.com/',
      'https://www.youtube.com/channel/abc-123_XY',
      'see https://youtu.be/abc-123_XY for more',
      '![alt](https://youtu.be/abc-123_XY)',
      '',
      nil
    ].each do |url|
      it "is not a video link: #{url.inspect}" do
        expect(described_class.from_url(url)).to be_nil
      end
    end
  end

  describe '#thumbnail_urls' do
    it 'lists the largest thumbnail first, then one every video has' do
      expect(described_class.new('abc-123_XY').thumbnail_urls).to eq [
        'https://img.youtube.com/vi/abc-123_XY/maxresdefault.jpg',
        'https://img.youtube.com/vi/abc-123_XY/hqdefault.jpg'
      ]
    end
  end

  describe '#watch_url' do
    it 'is the page of the video on YouTube' do
      expect(described_class.new('abc-123_XY').watch_url).to eq 'https://www.youtube.com/watch?v=abc-123_XY'
    end
  end

  describe '#thumbnail_url' do
    it 'is the size every video has' do
      expect(described_class.new('abc-123_XY').thumbnail_url).to eq 'https://img.youtube.com/vi/abc-123_XY/hqdefault.jpg'
    end
  end
end
