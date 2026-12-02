# frozen_string_literal: true

RSpec.describe MarkdownEditorHelper do
  describe '#markdown_text_area' do
    let(:form) { ActionView::Helpers::FormBuilder.new(:post, Post.new, helper, {}) }

    def textarea(html)
      Nokogiri::HTML.fragment(html).at_css('textarea')
    end

    it 'makes a textarea that says which type of editor to become and how tall to start' do
      html = helper.markdown_text_area(form, :body, type: :full, min_height: 300, class: 'form-control')

      expect(textarea(html).attributes.transform_values(&:value)).to include(
        'class' => 'form-control', 'data-markdown-editor' => 'full', 'data-markdown-editor-min-height' => '300'
      )
    end

    it 'keeps other data attributes' do
      html = helper.markdown_text_area(form, :body, type: :email, min_height: 120, data: { thing: 'x' })

      expect(textarea(html).attributes.transform_values(&:value)).to include(
        'data-markdown-editor' => 'email', 'data-thing' => 'x'
      )
    end

    it 'only asks for YouTube thumbnails when told to' do
      plain = helper.markdown_text_area(form, :body, type: :full, min_height: 300)
      thumbnails = helper.markdown_text_area(form, :body, type: :email, min_height: 120, youtube_thumbnails: true)

      expect(textarea(plain).key?('data-markdown-editor-youtube-thumbnails')).to be false
      expect(textarea(thumbnails).key?('data-markdown-editor-youtube-thumbnails')).to be true
    end

    it 'rejects an unknown type' do
      expect { helper.markdown_text_area(form, :body, type: :fancy, min_height: 300) }
        .to raise_error(ArgumentError, /Unknown editor type/)
    end
  end

  describe 'TOOLBARS' do
    it 'offers the email type only what emails can show' do
      expect(described_class::TOOLBARS[:email].flatten).to match_array(%w[bold italic ul ol link image])
    end

    it 'does not offer the full type anything the site cannot render' do
      expect(described_class::TOOLBARS[:full].flatten).not_to include('strike', 'task', 'code', 'codeblock')
    end
  end
end
