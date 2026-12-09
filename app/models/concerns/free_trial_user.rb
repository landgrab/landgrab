# frozen_string_literal: true

# A user's free trials (see "Free trial" in GLOSSARY.md), as the person who pays for them and as the trial
# referrer they came from
module FreeTrialUser
  extend ActiveSupport::Concern

  included do
    has_many :subscriptions_trial_referred, class_name: 'Subscription', foreign_key: 'trial_referrer_id',
                                            inverse_of: :trial_referrer, dependent: :nullify
  end

  # A user may only ever have one free trial, however it was offered
  def used_free_trial?
    subscriptions_subscribed.where.not(trial_started_at: nil).exists?
  end
end
