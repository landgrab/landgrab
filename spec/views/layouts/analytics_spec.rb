# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'layouts/_analytics' do # rubocop:disable RSpec/DescribeClass
  let(:script) { Nokogiri::HTML5.fragment(rendered).css('script').text }
  let(:evil) { "');alert(1);//</script><script>alert(2)</script>" }

  before do
    allow(ENV).to receive(:fetch).and_call_original
    allow(ENV).to receive(:fetch).with('MIXPANEL_PROJECT_TOKEN', false).and_return('token')
    allow(ENV).to receive(:fetch).with('MIXPANEL_PROJECT_TOKEN').and_return('token')
    allow(view).to receive(:user_signed_in?).and_return(false)
  end

  it 'tracks a normal event' do
    flash['a'] = { 'mixpanel' => [{ 'event_type' => 'Home Page', 'event_data' => { 'authed' => false } }] }

    render

    expect(script).to include('mixpanel.track("Home Page", {"authed":false});')
  end

  it 'cannot be broken out of by the event type or data' do
    flash['a'] = { 'mixpanel' => [{ 'event_type' => evil, 'event_data' => { 'x' => evil } }] }
    render

    expect(Nokogiri::HTML5.fragment(rendered).css('script').size).to eq(1)
    expect(script).to include("mixpanel.track(\"');alert(1);//")
    expect(script.scan('\\u003c/script').size).to eq(4)
  end
end
