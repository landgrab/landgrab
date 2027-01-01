# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Page descriptions for link previews' do
  def described_as
    ['meta[name="description"]', 'meta[property="og:description"]'].map do |selector|
      response.parsed_body.at_css(selector)&.[]('content')
    end
  end

  let(:project) { FactoryBot.create(:project, description: "## About\n\nRestoring the [moor](https://example.com) & its 'bogs'.") }

  it 'describes a project page with the words of its description' do
    get project_path(project)

    expect(described_as).to all(eq "About Restoring the moor & its 'bogs'.")
  end

  it 'describes a plot page with the words of its description' do
    get plot_path(FactoryBot.create(:plot, project:, description: 'The **north** field'))

    expect(described_as).to all(eq 'The north field')
  end

  it 'falls back to the project description for a plot without one' do
    get plot_path(FactoryBot.create(:plot, project:))

    expect(described_as).to all(start_with 'About Restoring the moor')
  end

  it 'shortens a long team description at a word' do
    get team_path(FactoryBot.create(:team, description: 'rewilding ' * 40))

    expect(described_as).to all(end_with('rewilding...').and(have_attributes(length: be <= 155)))
  end

  it 'gives no description when there is nothing to say' do
    get team_path(FactoryBot.create(:team))

    expect(described_as).to all(be_nil)
  end
end
