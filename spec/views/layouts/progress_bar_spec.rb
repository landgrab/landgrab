# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'layouts/_progress_bar' do # rubocop:disable RSpec/DescribeClass
  let(:texts) { Nokogiri::HTML5.fragment(rendered).css('.step-text') }

  {
    pay_first: ['Choose<br>Subscription', 'Pay', 'Create<br>Profile', 'Choose<br>Tile', "You're<br>Rewilding!"],
    register_first: ['Choose<br>Tile', 'Create<br>Profile', 'Choose<br>Subscription', 'Pay', "You're<br>Rewilding!"]
  }.each do |journey, expected|
    it "renders the #{journey} steps with line breaks" do
      render partial: 'layouts/progress_bar', locals: { step: 1, journey: }

      expect(texts.map(&:inner_html)).to eq(expected)
    end
  end

  it 'tells screen readers which steps are done' do
    render partial: 'layouts/progress_bar', locals: { step: 1, journey: :register_first }

    announced = Nokogiri::HTML5.fragment(rendered).css('.stepper-item .visually-hidden').map { |step| step.text.squish }
    expect(announced.first(2)).to eq ['Choose Tile: done', 'Create Profile: not done yet']
  end
end
