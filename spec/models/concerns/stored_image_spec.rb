# frozen_string_literal: true

require 'rails_helper'

RSpec.describe StoredImage do
  let(:png) { file_fixture('images/pixel.png') }
  let(:image_url) { 'https://images.example.com/hero.png' }
  let(:placeholder_url) { 'https://placehold.co/800x400?text=Big%20Wood' }

  def uploaded(fixture, content_type)
    Rack::Test::UploadedFile.new(file_fixture(fixture), content_type)
  end

  def stub_image_download(url = image_url, body: png.binread, content_type: 'image/png')
    stub_request(:get, url).to_return(status: 200, body:, headers: { 'Content-Type' => content_type })
  end

  # A URL saved before uploads were configured, so never downloaded
  def create_project_with_legacy_url
    allow(LandgrabService).to receive(:attachments_enabled?).and_return(false)
    create(:project, hero_image_url: image_url).tap do
      allow(LandgrabService).to receive(:attachments_enabled?).and_return(attachments_enabled)
    end
  end

  before do
    allow(LandgrabService).to receive(:attachments_enabled?).and_return(attachments_enabled)
  end

  context 'when attachments are not enabled' do
    let(:attachments_enabled) { false }

    it 'keeps a given URL without downloading it' do
      project = create(:project, hero_image_url: image_url)

      expect(project.reload.hero_image_url).to eq image_url
    end

    it 'displays the URL' do
      project = create(:project, hero_image_url: image_url)

      expect(project.hero_image_for_display(:web)).to eq image_url
    end

    it 'displays a placeholder when there is no URL' do
      project = create(:project, title: 'Big Wood')

      expect([project.hero_image_for_display, project.hero_image_placeholder?]).to eq [placeholder_url, true]
    end

    it 'clears the URL when removed' do
      project = create(:project, hero_image_url: image_url)

      project.update!(remove_hero_image: true)

      expect(project.reload.hero_image_url).to be_nil
    end
  end

  context 'when attachments are enabled' do
    let(:attachments_enabled) { true }

    it 'stores an uploaded image' do
      project = create(:project, hero_image: uploaded('images/pixel.png', 'image/png'))

      expect(project.reload.hero_image).to be_attached
    end

    it 'displays a stored image rather than its placeholder' do
      project = create(:project, hero_image: uploaded('images/pixel.png', 'image/png'))

      expect([project.hero_image_for_display, project.hero_image_placeholder?]).to eq [project.hero_image, false]
    end

    it 'clears a legacy URL once an image is uploaded' do
      project = create_project_with_legacy_url

      project.update!(hero_image: uploaded('images/pixel.png', 'image/png'))

      expect(project.reload.hero_image_url).to be_nil
    end

    it 'downloads a given URL into storage and clears the URL' do
      stub_image_download
      project = create(:project, hero_image_url: image_url)

      project.reload
      expect([project.hero_image.attached?, project.hero_image.filename.to_s, project.hero_image_url])
        .to eq [true, 'hero.png', nil]
    end

    it 'downloads a given URL only once when validated more than once' do
      stub = stub_image_download
      project = build(:project, hero_image_url: image_url)

      project.valid?
      project.save!

      expect(stub).to have_been_requested.once
    end

    it 'does not download an unchanged legacy URL when saved' do
      project = create_project_with_legacy_url

      project.update!(title: 'Renamed')

      expect(project.reload.hero_image_url).to eq image_url
    end

    it 'does not re-download a stored image when saved' do
      stub = stub_image_download
      project = create(:project, hero_image_url: image_url)

      project.update!(title: 'Renamed', hero_image_url: '')

      expect(stub).to have_been_requested.once
    end

    it 'rejects an upload and a URL given together' do
      project = build(:project, hero_image: uploaded('images/pixel.png', 'image/png'), hero_image_url: image_url)

      expect(project).not_to be_valid
    end

    it 'reports a URL that cannot be downloaded' do
      stub_request(:get, image_url).to_return(status: 404)
      project = build(:project, hero_image_url: image_url)

      project.valid?

      expect(project.errors[:hero_image_url]).to eq ['could not be downloaded (HTTP 404)']
    end

    it 'rejects a downloaded file which is not an image' do
      stub_image_download(body: '<html></html>', content_type: 'text/html')
      project = build(:project, hero_image_url: image_url)

      project.valid?

      expect(project.errors[:hero_image]).to eq ['must be a PNG, JPEG, WebP or GIF image']
    end

    it 'rejects an uploaded SVG' do
      project = build(:project, hero_image: uploaded('images/pixel.svg', 'image/svg+xml'))

      project.valid?

      expect(project.errors[:hero_image]).to eq ['must be a PNG, JPEG, WebP or GIF image']
    end

    it 'rejects an uploaded image which is too large' do
      stub_const('ImageAttachmentValidator::MAX_SIZE', 10)
      project = build(:project, hero_image: uploaded('images/pixel.png', 'image/png'))

      project.valid?

      expect(project.errors[:hero_image]).to eq ['must be smaller than 10 Bytes']
    end

    it 'removes a stored image' do
      project = create(:project, hero_image: uploaded('images/pixel.png', 'image/png'))

      project.update!(remove_hero_image: true)

      expect(project.reload.hero_image).not_to be_attached
    end

    it 'keeps a newly uploaded image even when asked to remove the old one' do
      project = create(:project, hero_image: uploaded('images/pixel.png', 'image/png'))

      project.update!(remove_hero_image: true, hero_image: uploaded('images/pixel.png', 'image/png'))

      expect(project.reload.hero_image).to be_attached
    end
  end

  describe 'image dimensions' do
    let(:attachments_enabled) { true }
    let(:png) { Vips::Image.black(2000, 1200).write_to_buffer('.png') }
    let(:project) do
      create(:project).tap do |project|
        project.hero_image.attach(io: StringIO.new(png), filename: 'field.png', content_type: 'image/png')
      end
    end

    it 'gives the size of the resized image' do
      project.hero_image.analyze

      expect(project.hero_image_dimensions(:web)).to eq(width: 1333, height: 800)
    end

    it 'does not claim a small image is enlarged' do
      project.logo.attach(io: file_fixture('images/pixel.png').open, filename: 'logo.png', content_type: 'image/png')
      project.logo.analyze

      expect(project.logo_dimensions(:thumb)).to eq(width: 1, height: 1)
    end

    it 'has none before the image is analysed' do
      expect(project.hero_image_dimensions(:web)).to eq({})
    end

    it 'has none for an external URL' do
      project = create_project_with_legacy_url

      expect(project.hero_image_dimensions(:web)).to eq({})
    end

    it 'has none for a placeholder' do
      expect(create(:project, hero_image_url: nil).hero_image_dimensions(:web)).to eq({})
    end
  end

  describe 'hero image variants' do
    let(:attachments_enabled) { true }
    # A half transparent PNG, wider than any variant
    let(:png) do
      Vips::Image.black(2000, 1200, bands: 4).new_from_image([0, 128, 0, 128]).cast(:uchar)
                 .copy(interpretation: :srgb).write_to_buffer('.png')
    end
    let(:plot) do
      create(:plot).tap do |plot|
        plot.hero_image.attach(io: StringIO.new(png), filename: 'field.png', content_type: 'image/png')
      end
    end

    def processed(variant)
      Vips::Image.new_from_buffer(plot.hero_image.variant(variant).processed.download, '')
    end

    it 'makes a small WebP, cropped to 2:1, for cards' do
      image = processed(:thumb)

      expect([image.get('vips-loader'), image.width, image.height]).to eq ['webpload_buffer', 600, 300]
    end

    it 'makes an uncropped WebP which keeps transparency for pages' do
      image = processed(:web)

      expect([image.get('vips-loader'), image.width, image.height, image.has_alpha?])
        .to eq ['webpload_buffer', 1333, 800, true]
    end

    it 'makes a JPEG on a white background for link previews' do
      image = processed(:share)

      # Half green over white; JPEG is lossy, so only roughly
      expect([image.get('vips-loader'), image.getpoint(0, 0)])
        .to match ['jpegload_buffer', [be_within(3).of(127), be_within(3).of(191), be_within(3).of(127)]]
    end
  end
end
