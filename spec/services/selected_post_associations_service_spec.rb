# frozen_string_literal: true

require 'rails_helper'

RSpec.describe SelectedPostAssociationsService do
  describe '.call with a preset' do
    let(:post) { Post.new }

    it 'selects a preset project' do
      project = create(:project)

      result = described_class.call(post: post, preset_type: 'Project', preset_id: project.hashid)

      expect(result[:project_ids]).to eq([project.hashid])
    end

    it 'selects a preset tile by its w3w address' do
      tile = create(:tile)

      result = described_class.call(post: post, preset_type: 'Tile', preset_id: tile.hashid)

      expect(result[:tile_w3w_list]).to eq(tile.w3w)
    end

    it 'ignores types that are not presettable' do
      result = described_class.call(post: post, preset_type: 'User', preset_id: 'abc')

      expect(result).to eq(team_ids: [], project_ids: [], plot_ids: [], tile_w3w_list: '')
    end

    it 'ignores a preset id that matches nothing' do
      result = described_class.call(post: post, preset_type: 'Plot', preset_id: 'nope')

      expect(result[:plot_ids]).to eq([])
    end
  end
end
