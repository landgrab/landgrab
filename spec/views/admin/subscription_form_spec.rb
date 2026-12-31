# frozen_string_literal: true

RSpec.describe 'admin/subscriptions/_form' do # rubocop:disable RSpec/DescribeClass
  it 'says that leaving a linked record blank unlinks it' do
    render partial: 'admin/subscriptions/form', locals: { subscription: create(:subscription) }

    expect(rendered).to include('Leave blank to unlink the subscriber.',
                                'Leave blank to unlink the redeemer.',
                                'Leave blank to unlink the tile.')
  end
end
