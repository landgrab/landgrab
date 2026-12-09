# frozen_string_literal: true

module SignUpJourneyHelper
  def sign_up_heading(journey)
    site_title = ENV.fetch('SITE_TITLE', 'LandGrab')

    case journey.kind
    when :gift then journey.sender_name.present? ? "A gift from #{journey.sender_name}" : 'This is a gift'
    when :trial then "You've been given a free trial#{" of #{journey.project.title}" if journey.project} – no card needed"
    when :trial_referral then "Free trial from #{journey.sender_name} – no card needed"
    when :referral then "#{journey.sender_name} has invited you to #{site_title}"
    else "Register for #{site_title}"
    end
  end
end
