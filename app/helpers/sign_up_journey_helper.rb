# frozen_string_literal: true

module SignUpJourneyHelper
  # The heading, less the site name where it has one: the layout adds that to the tab title
  def sign_up_page_title(journey)
    case journey.kind
    when :gift, :trial, :trial_referral then sign_up_heading(journey)
    when :referral then "#{journey.sender_name} has invited you"
    else 'Register'
    end
  end

  def sign_up_heading(journey)
    site_title = LandgrabService.site_title

    case journey.kind
    when :gift then journey.sender_name.present? ? "A gift from #{journey.sender_name}" : 'This is a gift'
    when :trial then "You've been given a free trial#{" of #{journey.project.title}" if journey.project} – no card needed"
    when :trial_referral then "Free trial from #{journey.sender_name} – no card needed"
    when :referral then "#{journey.sender_name} has invited you to #{site_title}"
    else "Register for #{site_title}"
    end
  end
end
