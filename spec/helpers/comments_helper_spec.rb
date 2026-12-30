# frozen_string_literal: true

RSpec.describe CommentsHelper do
  describe '#render_comment_text' do
    it 'escapes markup and keeps line breaks' do
      html = helper.render_comment_text(Comment.new(text: "<b>Hi</b>\nthere"))

      expect(html).to eq("<p>&lt;b&gt;Hi&lt;/b&gt;\n<br />there</p>")
    end
  end
end
