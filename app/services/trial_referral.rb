# frozen_string_literal: true

# The referrer named by a trial referral link (see "Trial referral" in GLOSSARY.md) and anything wrong with it.
# Whatever still checks out is kept: a referrer who can't be used is dropped with a warning, and the
# rest of the journey carries on.
class TrialReferral
  attr_reader :referrer, :warnings

  def initialize(referrer: nil, warnings: [])
    @referrer = referrer
    @warnings = warnings
  end

  class << self
    # `user` is the person following the link, once known; they can't be referred by themselves
    def from_params(referrer_token:, promo_code:, user: nil)
      return new if referrer_token.blank?

      referrer = User.find_by(referral_token: referrer_token)
      usable_referrer = referrer unless referrer == user

      new(referrer: usable_referrer, warnings: warnings_for(referrer:, user:, promo_code:))
    end

    private

    def warnings_for(referrer:, user:, promo_code:)
      return ["We couldn't tell who sent this link, so it isn't linked to anyone."] if referrer.nil?
      return ["You can't be referred by yourself, so this link isn't linked to anyone."] if referrer == user
      return ["This link doesn't include a free trial, so there is no trial to apply."] unless promo_code&.free_trial?

      []
    end
  end
end
