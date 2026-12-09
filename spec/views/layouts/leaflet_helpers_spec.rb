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

  context 'with OS_DATA_HUB_API_KEY' do
    before { stub_const('ENV', ENV.to_hash.except('ARCGIS_API_KEY').merge('OS_DATA_HUB_API_KEY' => 'os-key')) }

    it 'offers a separate layer for each OS style' do
      render

      expect(script).to include("baseMaps['OS Road'] = osLayer('Road')")
      expect(script).to include("baseMaps['OS Outdoor'] = osLayer('Outdoor')")
      expect(script).to include("baseMaps['OS Light'] = osLayer('Light')")
      expect(script).to include('key: "os-key"')
    end

    it 'stays on free OpenData zoom levels, with the OS attribution for the current year' do
      render

      expect(script).to include('maxNativeZoom: 16')
      expect(script).to include("Contains OS data &copy; Crown copyright and database right #{Time.current.year}")
    end

    it 'does not offer the Esri layer when only the OS key is set' do
      render

      expect(script).not_to include('Esri Satellite')
    end

    it 'cannot be broken out of by the key' do
      stub_const('ENV', ENV.to_hash.merge('OS_DATA_HUB_API_KEY' => "');alert(1);//</script><script>alert(2)</script>"))

      render

      expect(Nokogiri::HTML5.fragment(rendered).css('script').size).to eq(1)
    end
  end

  context 'when neither key is set' do
    before { stub_const('ENV', ENV.to_hash.except('ARCGIS_API_KEY', 'OS_DATA_HUB_API_KEY')) }

    it 'leaves out the OS layers' do
      render

      expect(script).not_to include('OS Road')
    end
  end
end
