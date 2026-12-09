# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'layouts/_leaflet_helpers' do # rubocop:disable RSpec/DescribeClass
  let(:script) { Nokogiri::HTML5.fragment(rendered).css('script').text }

  context 'when ARCGIS_API_KEY is set' do
    before { stub_const('ENV', ENV.to_hash.merge('ARCGIS_API_KEY' => 'AAPK-key')) }

    it 'offers Esri Satellite alongside the other layers' do
      render

      expect(script).to include("baseMaps['Esri Satellite']")
      expect(script).to include('token: "AAPK-key"')
    end

    it 'keeps Google as the layer shown by default' do
      render

      expect(script).to include('layer_google.addTo(map)')
      expect(script).not_to include('layer_esri.addTo(map)')
    end

    it 'cannot be broken out of by the key' do
      stub_const('ENV', ENV.to_hash.merge('ARCGIS_API_KEY' => "');alert(1);//</script><script>alert(2)</script>"))

      render

      expect(Nokogiri::HTML5.fragment(rendered).css('script').size).to eq(1)
    end
  end

  context 'when ARCGIS_API_KEY is not set' do
    before { stub_const('ENV', ENV.to_hash.except('ARCGIS_API_KEY')) }

    it 'leaves Esri Satellite out and keeps the other layers' do
      render

      expect(script).not_to include('Esri Satellite')
      expect(script).to include("'Google': layer_google")
      expect(script).to include("'OpenStreetMap': layer_osm")
    end
  end

  context 'with MAPTILER_API_KEY' do
    before { stub_const('ENV', ENV.to_hash.except('ARCGIS_API_KEY').merge('MAPTILER_API_KEY' => 'mt-key')) }

    it 'offers MapTiler Satellite, with imagery only and no labelled hybrid layer' do
      render

      expect(script).to include("baseMaps['MapTiler Satellite'] = layer_maptiler")
      expect(script).to include('key: "mt-key"')
      expect(script).to include('satellite-v4/256')
      expect(script).not_to include('hybrid')
    end

    it 'shows the MapTiler attribution and logo' do
      render

      expect(script).to include('https://www.maptiler.com/copyright/')
      expect(script).to include('alt="MapTiler logo"')
    end

    it 'keeps Google as the default layer' do
      render

      expect(script).to include('layer_google.addTo(map)')
      expect(script).not_to include('layer_maptiler.addTo(map)')
    end

    it 'cannot be broken out of by the key' do
      stub_const('ENV', ENV.to_hash.merge('MAPTILER_API_KEY' => "');alert(1);//</script><script>alert(2)</script>"))

      render

      expect(Nokogiri::HTML5.fragment(rendered).css('script').size).to eq(1)
    end
  end

  context 'when MAPTILER_API_KEY is not set' do
    before { stub_const('ENV', ENV.to_hash.except('MAPTILER_API_KEY')) }

    it 'leaves out MapTiler Satellite and its logo' do
      render

      expect(script).not_to include('MapTiler')
    end
  end
end
