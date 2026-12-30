# frozen_string_literal: true

RSpec.describe FiltererHelper do
  describe '#user_filter_options' do
    it 'labels each user with their name and email, preselecting the given one' do
      user = create(:user, first_name: 'Ada', last_name: 'Byron', email: 'ada@example.com')

      html = helper.user_filter_options(User.all, user.hashid)

      expect(html).to eq(%(<option selected="selected" value="#{user.hashid}">Ada Byron (ada@example.com)</option>))
    end
  end

  describe '#grouped_plot_options' do
    let!(:project) { create(:project, title: 'Alpha Project') }
    let!(:plot) { create(:plot, project:, title: 'Grouped Plot') }

    it 'groups plots under their project' do
      expect(helper.grouped_plot_options).to match(%r{<optgroup label="Alpha Project">.*Grouped Plot.*</optgroup>}m)
    end

    it 'preselects the given plot' do
      html = helper.grouped_plot_options(plot.hashid)

      expect(html).to include(%(<option selected="selected" value="#{plot.hashid}">Grouped Plot</option>))
    end
  end
end
