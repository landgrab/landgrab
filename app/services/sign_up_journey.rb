# frozen_string_literal: true

# How a visitor arrived at registration (see "Journey" in GLOSSARY.md), worked out from the page they will be sent
# to once they have signed up: Devise's stored location, which already holds the redemption invite, free-trial
# checkout or referral link they followed. Anything that isn't such a link, or doesn't check out, is direct.
class SignUpJourney
  attr_reader :kind, :project, :sender_name

  def initialize(kind: :direct, project: nil, sender_name: nil)
    @kind = kind
    @project = project
    @sender_name = sender_name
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
      when %w[checkout checkout] then trial_journey(query)
      when %w[registrations referral] then referral_journey(route[:referral_token])
      end
    end

    def gift_journey(invite_id, token)
      invite = RedemptionInvite.find_by_hashid(invite_id)
      return unless invite&.verify_token(token)

      subscription = invite.subscription
      new(kind: :gift, project: subscription.project, sender_name: subscription.subscriber&.display_name)
    end

    def trial_journey(query)
      return unless PromoCode.find_by(code: query['code'])&.free_trial?

      new(kind: :trial, project: checkout_project(query))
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
