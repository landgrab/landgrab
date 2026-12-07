# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'projects/_card' do # rubocop:disable RSpec/DescribeClass
  let(:project) { build_stubbed(:project, title: 'Card Project', description:) }
  let(:html) { Nokogiri::HTML5.fragment(rendered) }

  before { render partial: 'projects/card', locals: { project: } }

  context 'with markup in the description' do
    let(:description) { %(Hello <script>alert(1)</script> **world** <img src="x" onerror="alert(2)">) }

    it 'neutralises scripts and event handlers but still renders markdown' do
      expect(html.css('script')).to be_empty
      expect(rendered).not_to include('onerror')
      expect(html.css('.card-text strong').text).to eq('world')
    end
  end

  context 'with a long description' do
    let(:description) { "#{'Lorem ipsum ' * 200}<em>#{'emphasised ' * 200}</em> <span class=\"never-closed" }

    it 'is truncated and has no broken markup' do
      expect(html.css('.card-text').text.strip.length).to be <= 1000
      expect(rendered).not_to include('never-closed')
      expect(rendered).not_to include('emphasised')
    end
  end
end
