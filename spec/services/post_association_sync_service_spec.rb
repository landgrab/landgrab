# frozen_string_literal: true

require 'rails_helper'

RSpec.describe PostAssociationSyncService do
  describe '.call' do
    let(:post) { create(:post) }
    let(:tile) { create(:tile, w3w: 'filled.count.soap') }

    it 'finds a tile whose address was typed with capitals, as a phone keyboard may' do
      tile

      described_class.call(post, tile_w3w_list: ' ///Filled.Count.Soap, ')

      expect(post.associated_tiles.reload).to contain_exactly(tile)
      expect(described_class.unknown_w3w_addresses('///Filled.Count.Soap')).to be_empty
    end
  end
end
