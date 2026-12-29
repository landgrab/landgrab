# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'layouts/_messages' do # rubocop:disable RSpec/DescribeClass
  let(:alert_classes) { Nokogiri::HTML.fragment(rendered).css('.alert').pluck('class') }

  {
    'notice' => 'success',
    'alert' => 'warning',
    'success' => 'success',
    'danger' => 'danger',
    'warning' => 'warning',
    'info' => 'info'
  }.each do |key, style|
    it "renders a #{key} flash as a #{style} alert" do
      flash[key] = 'Hello there'

      render

      expect(alert_classes).to eq(["alert alert-#{style} alert-dismissible fade show m-3"])
    end
  end

  it 'can be dismissed' do
    flash[:notice] = 'Hello there'

    render

    expect(Nokogiri::HTML.fragment(rendered).css('.alert button[data-bs-dismiss="alert"]').size).to eq(1)
  end

  it 'does not render the analytics flash' do
    flash['a'] = { 'mixpanel' => [] }

    render

    expect(alert_classes).to be_empty
  end
end
