# frozen_string_literal: true

RSpec.describe 'layouts/_settings_nav' do # rubocop:disable RSpec/DescribeClass
  it 'marks only the current page for screen readers' do
    render partial: 'layouts/settings_nav', locals: { current_page: :password }

    expect(rendered).to have_css('a[aria-current="page"]', count: 1, text: 'Password')
  end
end
