# frozen_string_literal: true

RSpec.describe Admin::PlotsController do
  render_views

  before { sign_in(create(:user, admin: true)) }

  it 'counts the corners of a plot, not the closing point too' do
    create(:plot, polygon: 'POLYGON ((-0.02018 51.51576, -0.02002 51.51591, -0.01981 51.51558, -0.02018 51.51576))')

    get :index

    expect(response.parsed_body.css('tbody td').map { |cell| cell.text.strip }).to include('3 points')
  end

  it 'counts the same way in the CSV export' do
    create(:plot, polygon: 'POLYGON ((-0.02018 51.51576, -0.02002 51.51591, -0.01981 51.51558, -0.02018 51.51576))')

    get :index, format: :csv

    expect(CSV.parse(response.body, headers: true).first['Polygon Points']).to eq('3')
  end
end
