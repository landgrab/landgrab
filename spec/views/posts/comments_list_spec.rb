# frozen_string_literal: true

RSpec.describe 'posts/_comments_list' do # rubocop:disable RSpec/DescribeClass
  let(:post) { create(:post) }
  let(:text) { "First line\nSecond line <script>alert(1)</script>" }

  before do
    Comment.create!(post:, author: create(:user), public: true, text:)
    allow(view).to receive_messages(current_user: nil, user_signed_in?: false)

    render partial: 'posts/comments_list', locals: { post:, can_comment: false }
  end

  it 'keeps the line breaks in a comment' do
    expect(rendered).to match(%r{First line\s*<br\s*/?>\s*Second line})
  end

  it 'does not also say there are none' do
    expect(rendered).not_to include('None yet')
  end

  it 'escapes any HTML in a comment' do
    expect(rendered).to include('&lt;script&gt;')
    expect(rendered).not_to include('<script>')
  end

  it "offers no way to delete someone else's comment" do
    expect(rendered).not_to include('Delete')
  end

  it 'lets the author delete their own comment' do
    author = create(:user)
    comment = Comment.create!(post:, author:, public: true, text: 'Mine')
    allow(view).to receive_messages(current_user: author, user_signed_in?: true)

    render partial: 'posts/comments_list', locals: { post:, can_comment: true }

    expect(rendered).to have_css("form[action='#{comment_path(comment)}'] button", text: 'Delete')
  end
end
