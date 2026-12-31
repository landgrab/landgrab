# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Devise::Mailer do
  describe '#reset_password_instructions' do
    def greeting(user)
      body = described_class.reset_password_instructions(user, 'token').body.decoded
      Nokogiri::HTML5(body).at_css('p').text
    end

    it 'greets the user by their first name' do
      expect(greeting(create(:user, first_name: 'Robin'))).to eq 'Hey Robin!'
    end

    it 'greets a user without a first name by the start of their email address' do
      expect(greeting(create(:user, first_name: nil, email: 'sam.field@example.com'))).to eq 'Hey sam.field!'
    end
  end

  describe 'the password reset link' do
    it 'says how long it lasts' do
      body = described_class.reset_password_instructions(create(:user), 'token').body.decoded

      expect(Devise.reset_password_within).to eq 6.hours
      expect(body).to include('This link expires in 6 hours.')
    end
  end
end
