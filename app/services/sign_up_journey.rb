# frozen_string_literal: true

# How a visitor arrived at registration (see "Journey" in GLOSSARY.md), worked out from the page they will be sent
# to once they have signed up: Devise's stored location, which already holds the redemption invite, free-trial
# checkout or referral link they followed. Anything that isn't such a link, or doesn't check out, is direct.
# A part of a link that doesn't check out is left out and reported in `warnings` rather than blocking them.
class SignUpJourney
  attr_reader :kind, :project, :sender_name, :warnings

  def initialize(kind: :direct, project: nil, sender_name: nil, warnings: [])
    @kind = kind
    @project = project
    @sender_name = sender_name
    @warnings = warnings
  end

  def invited?
    kind != :direct
  end

  class << self
    def from_location(location)
      return new if location.blank?

      uri = URI.parse(location)
      route = Rails.application.routes.recognize_path(uri.path, method: :get)
      query = Rack::Utils.parse_query(uri.query)

      journey_for(route, query) || new
    rescue URI::InvalidURIError, ActionController::RoutingError
      new
    end

    private

    def journey_for(route, query)
      case route.values_at(:controller, :action)
      when %w[redemption_invites redeem] then gift_journey(route[:id], route[:token])
      when %w[checkout checkout] then checkout_journey(query)
      when %w[registrations referral] then referral_journey(route[:referral_token])
      end
    end

    def gift_journey(invite_id, token)
      invite = RedemptionInvite.find_by_hashid(invite_id)
      return unless invite&.verify_token(token)

      subscription = invite.subscription
      new(kind: :gift, project: subscription.project, sender_name: subscription.subscriber&.display_name)
    end

    # A free-trial checkout link, which names a referrer too when it is a trial referral. A referrer without a
    # free trial is only a referral; neither means there is nothing invited about the link.
    def checkout_journey(query)
      promo_code = PromoCode.find_by(code: query['code'])
      referral = TrialReferral.from_params(referrer_token: query['referrer'], promo_code:)
      kind = checkout_kind(promo_code, referral)
      return unless kind

      new(kind:, project: checkout_project(query), sender_name: referral.referrer&.display_name, warnings: referral.warnings)
    end

    def checkout_kind(promo_code, referral)
      if promo_code&.free_trial?
        referral.referrer ? :trial_referral : :trial
      elsif referral.referrer
        :referral
      end
    end

    def referral_journey(referral_token)
      referrer = User.find_by(referral_token:)
      return unless referrer

      new(kind: :referral, sender_name: referrer.display_name)
    end

    # The project a checkout is within: that of its price, else its tile, else the one named outright
    def checkout_project(query)
      Price.find_by_hashid(query['price'].to_s.upcase)&.project ||
        Tile.find_by_hashid(query['tile'].to_s.upcase)&.project ||
        (Project.find_from_param(query['project']) if query['project'].present?)
    end
  end
end
