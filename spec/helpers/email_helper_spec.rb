# frozen_string_literal: true

RSpec.describe EmailHelper do
  describe '#email_greeting' do
    it 'greets by name' do
      expect(helper.email_greeting('Freya')).to eq('Hey Freya,')
    end
  end

  describe '#email_button' do
    it 'links to the url when given one' do
      html = helper.email_button('Go', 'https://example.com/x')

      expect(Nokogiri::HTML.fragment(html).at_css('a')).to have_attributes(text: 'Go', attributes: include('href'))
    end

    it 'is plain bracketed text with no link when given no url' do
      expect(helper.email_button('Go')).to eq('[[ Go ]]')
    end
  end

  describe '#subscription_confirmation_redeemer_to_choose_tile_line' do
    it 'escapes the redeemer name' do
      html = helper.safe_join([helper.subscription_confirmation_redeemer_to_choose_tile_line('<b>Orla</b>')])

      expect(html).to include('&lt;b&gt;Orla&lt;/b&gt;')
    end
  end
end
