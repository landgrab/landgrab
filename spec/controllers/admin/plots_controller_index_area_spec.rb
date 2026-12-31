# frozen_string_literal: true

RSpec.describe Admin::PlotsController do
  render_views

  before do
    sign_in(create(:user, admin: true))
    create(:plot, polygon: 'POLYGON ((0 0, 0.001 0, 0.001 0.001, 0 0.001, 0 0))')
    create(:plot, polygon: 'POLYGON ((0.01 0, 0.011 0, 0.011 0.001, 0.01 0.001, 0.01 0))')
  end

  def per_plot_area_queries(&)
    count = 0
    counter = ->(*, payload) { count += 1 if payload[:name] == 'Plot Area' }
    ActiveSupport::Notifications.subscribed(counter, 'sql.active_record', &)
    count
  end

  it 'shows each area without a query per plot' do
    expect(per_plot_area_queries { get :index }).to eq 0
    expect(response.body.scan('12309.1 m²').size).to eq 2
  end

  it 'does the same in the CSV export' do
    expect(per_plot_area_queries { get :index, format: :csv }).to eq 0
    expect(CSV.parse(response.body, headers: true).pluck('Area')).to eq ['12309.1 m²'] * 2
  end
end
