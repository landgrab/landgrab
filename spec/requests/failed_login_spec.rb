# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Failing to sign in' do
  def log_in(email)
    post user_session_path, params: { user: { email:, password: 'wrong-password' } }
  end

  it 'suggests social sign-in and a password reset' do
    create(:user, email: 'freya@example.com')

    log_in('freya@example.com')

    expect(flash[:alert]).to include('Google or LinkedIn', 'Forgot your password?')
  end

  it 'says the same for a linked account and an unknown email' do
    create(:auth_identity, user: create(:user, email: 'freya@example.com'))

    log_in('freya@example.com')
    linked_message = flash[:alert]
    log_in('nobody@example.com')

    expect(flash[:alert]).to eq linked_message
  end
end
