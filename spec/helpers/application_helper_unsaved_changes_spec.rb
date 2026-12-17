# frozen_string_literal: true

RSpec.describe ApplicationHelper do
  describe '#unsaved_changes_data' do
    it 'marks a form to warn before leaving, starting without changes' do
      expect(helper.unsaved_changes_data(Post.new)).to eq(warn_unsaved: true)
    end

    it 'marks a form shown again after a failed save as already changed' do
      post = Post.new
      post.validate

      expect(helper.unsaved_changes_data(post)).to eq(warn_unsaved: true, warn_unsaved_dirty: true)
    end
  end
end
