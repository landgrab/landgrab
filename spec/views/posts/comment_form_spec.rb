# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'posts/_comment_form' do # rubocop:disable RSpec/DescribeClass
  let(:html) { Nokogiri::HTML5.fragment(rendered) }

  it 'labels the comment box for screen readers' do
    render 'posts/comment_form', comment: create(:post).comments.new

    expect(html.at_css("label[for='#{html.at_css('textarea')['id']}']").text).to eq 'Your comment'
  end
end
