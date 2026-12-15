# frozen_string_literal: true

RSpec.describe TileVideoRouteKmzService do
  let(:tile) { create(:tile, w3w: 'filled.count.soap', southwest: 'POINT(-0.001 51.5)', northeast: 'POINT(-0.00096 51.50003)') }
  let(:part) { TileVideoRoutePlanner.call([tile]).first }
  let(:files) do
    Zip::InputStream.open(StringIO.new(described_class.call(part))) do |zip|
      files = {}
      while (entry = zip.get_next_entry)
        files[entry.name] = zip.read
      end
      files
    end
  end

  def parse(name)
    doc = Nokogiri::XML(files.fetch(name))
    doc.remove_namespaces!
    doc
  end

  it 'holds DJI\'s two route files in a wpmz folder' do
    expect(files.keys).to contain_exactly('wpmz/template.kml', 'wpmz/waylines.wpml')
  end

  %w[wpmz/template.kml wpmz/waylines.wpml].each do |name|
    context "when reading #{name}" do
      it 'declares a Mavic 3 Enterprise, returning home at 20 m' do
        doc = parse(name)

        expect(doc.at_xpath('//missionConfig/droneInfo/droneEnumValue').text).to eq '77'
        expect(doc.at_xpath('//missionConfig/droneInfo/droneSubEnumValue').text).to eq '0'
        expect(doc.at_xpath('//missionConfig/finishAction').text).to eq 'goHome'
        expect(doc.at_xpath('//missionConfig/globalRTHHeight').text).to eq '20'
      end

      it 'has a waypoint above the tile centre at each end of the climb' do
        coordinates = parse(name).xpath('//Placemark/Point/coordinates').map { |node| node.text.split(',').map { |i| Float(i) } }

        expect(coordinates.size).to eq 2
        expect(coordinates.uniq.size).to eq 1
        expect(coordinates.first.first).to be_within(1e-9).of(-0.00098)
        expect(coordinates.first[1]).to be_within(1e-9).of(51.500015)
      end

      it 'numbers the waypoints from 0' do
        expect(parse(name).xpath('//Placemark/index').map(&:text)).to eq %w[0 1]
      end

      it 'points the camera down and records a file named after the tile, then stops recording' do
        doc = parse(name)

        expect(doc.xpath('//action/actionActuatorFunc').map(&:text)).to eq %w[gimbalRotate startRecord stopRecord]
        expect(doc.at_xpath('//gimbalPitchRotateAngle').text).to eq '-90'
        expect(doc.at_xpath('//startRecord/..//fileSuffix | //fileSuffix').text).to eq 'filled.count.soap'
      end
    end
  end

  it 'measures heights from the takeoff point' do
    expect(parse('wpmz/template.kml').at_xpath('//waylineCoordinateSysParam/heightMode').text).to eq 'relativeToStartPoint'
    expect(parse('wpmz/waylines.wpml').at_xpath('//Folder/executeHeightMode').text).to eq 'relativeToStartPoint'
  end

  it 'flies the climb between 20 m and 2 m at 2 m per second' do
    doc = parse('wpmz/waylines.wpml')

    expect(doc.xpath('//Placemark/executeHeight').map(&:text)).to eq %w[20 2]
    expect(doc.at_xpath('//Placemark/waypointSpeed').text).to eq '2'
  end
end
