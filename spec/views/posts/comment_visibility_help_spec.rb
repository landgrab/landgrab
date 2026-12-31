# frozen_string_literal: true

RSpec.describe 'posts/_comment_form' do # rubocop:disable RSpec/DescribeClass
  it 'says who can see a private comment' do
    render partial: 'posts/comment_form', locals: { comment: create(:post).comments.new }

    checkbox = Nokogiri::HTML.fragment(rendered).at_css('input[type=checkbox]')
    help = Nokogiri::HTML.fragment(rendered).at_css("##{checkbox['aria-describedby']}")
    expect(help.text).to eq 'If unticked, only you and the site team can see it.'
  end
end
