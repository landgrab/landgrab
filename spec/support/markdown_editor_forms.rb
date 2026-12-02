# frozen_string_literal: true

# For a controller spec with render_views, signed in as an admin: the new form's Markdown fields become
# editors of the given types, keyed by the field's id
RSpec.shared_examples 'a new form with Markdown editors' do |expected_types|
  it 'makes each Markdown field an editor of the right type' do
    get :new

    editors = response.parsed_body.css('textarea[data-markdown-editor]')
    expect(editors.to_h { |textarea| [textarea['id'], textarea['data-markdown-editor']] }).to eq(expected_types)
  end
end
