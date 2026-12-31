# frozen_string_literal: true

require 'rails_helper'

RSpec.describe EmailValidator do
  subject(:errors) do
    invite = RedemptionInvite.new(recipient_email: email)
    invite.validate
    invite.errors[:recipient_email]
  end

  context 'with an apostrophe before the @' do
    let(:email) { "o'example@example.com" }

    it { is_expected.to be_empty }
  end

  context 'with no domain' do
    let(:email) { "o'example" }

    it { is_expected.to include('must be a valid email address') }
  end
end
