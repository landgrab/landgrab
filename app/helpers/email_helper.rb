# frozen_string_literal: true

# The fixed framing around the email copy an admin writes per project (see GLOSSARY.md). The mailers and the admin
# project form both read it from here, so the form's before/after preview cannot drift from what is actually sent.
module EmailHelper
  GREETING = 'Hey %<name>s,'
  TILE_REMINDER_BUTTON = 'Choose your tile'
  REDEMPTION_REMINDER_BUTTON = 'Redeem or gift your subscription'
  SUBSCRIPTION_CONFIRMATION_BUTTON = 'View your subscription'
  FIND_TILE_BUTTON = 'Find a tile'
  VIEW_TILE_LINK = 'view this tile'
  BUTTON_STYLE = 'display: inline-block; padding: 10px 20px; background-color: #0d6efd; color: #ffffff; ' \
                 'text-decoration: none; border-radius: 4px;'

  # Markdown as simple, sanitised email HTML (see EmailMarkdownService)
  def email_markdown(text, link_images_to: nil)
    EmailMarkdownService.render(text, link_images_to:)
  end

  # Rendered HTML with relative links made absolute but nothing removed, for copy which may use any formatting
  def email_absolute_links(html)
    return if html.blank?

    EmailMarkdownService.absolutise_links(html).html_safe # rubocop:disable Rails/OutputSafety
  end

  def email_greeting(name)
    format(GREETING, name:)
  end

  # A button in an email, which must have somewhere to go
  def email_button(label, url)
    raise ArgumentError, "No url for the #{label.inspect} button" if url.blank?

    link_to(label, url, style: BUTTON_STYLE)
  end

  def subscription_confirmation_trial_line
    'Your subscription is currently a free trial.'
  end

  # tile_code is the tile's what3words address and link the "view this tile" link, both already safe HTML
  def subscription_confirmation_tile_line(tile_code, link)
    safe_join(['Your subscription is linked to ', tile_code, ': ', link, '.'])
  end

  def subscription_confirmation_redeem_line
    'The next step is to redeem your subscription yourself, or to send it to someone as a gift.'
  end

  def subscription_confirmation_choose_tile_line
    'The next step is to choose your tile.'
  end

  def subscription_confirmation_redeemer_to_choose_tile_line(redeemer_name)
    "The next step is for #{redeemer_name} to choose a tile."
  end
end
