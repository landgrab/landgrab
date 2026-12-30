# frozen_string_literal: true

module ApplicationHelper
  # Data attributes for a form that should warn before the page is left with unsaved changes
  # (see layouts/_unsaved_changes_warning). A form shown again after a failed save already holds unsaved work.
  def unsaved_changes_data(record)
    data = { warn_unsaved: true }
    data[:warn_unsaved_dirty] = true if record.errors.any?
    data
  end

  # A provider's button only appears once its OAuth credentials are configured
  def enabled_login_providers
    AuthIdentity::PROVIDER_NAMES.select { |provider, _name| login_provider_configured?(provider) }
  end

  def login_provider_configured?(provider)
    case provider
    when 'google_oauth2'
      ENV['GOOGLE_CLIENT_ID'].present? && ENV['GOOGLE_CLIENT_SECRET'].present?
    when 'linkedin'
      ENV['LINKEDIN_CLIENT_ID'].present? && ENV['LINKEDIN_CLIENT_SECRET'].present?
    else
      false
    end
  end

  def login_provider_authorize_path(provider)
    case provider
    when 'google_oauth2'
      user_google_oauth2_omniauth_authorize_path
    when 'linkedin'
      user_linkedin_omniauth_authorize_path
    end
  end

  # Serialises a value as a JavaScript literal that is safe to place inside an inline <script>:
  # quotes are escaped by to_json, and json_escape turns <, > and & into \u escapes so the value
  # cannot close the script tag or start an HTML comment.
  def script_json(value)
    json_escape(value.to_json).html_safe # rubocop:disable Rails/OutputSafety
  end

  def title(text)
    content_for :title, text

    text
  end

  # At most two public projects, which is all we need to tell none, one and several apart
  def public_projects_peek
    @public_projects_peek ||= Project.publicly_listed.order(:id).limit(2).to_a
  end

  def multiple_public_projects?
    public_projects_peek.size > 1
  end

  # Header links as [text, href]. Inside a project, Explore is that project's and the way to another project is
  # a deliberate "Switch project" step; outside one, Explore only appears when there is exactly one project to explore.
  def navbar_links(project:, user:)
    [*project_navbar_links(project), *account_navbar_links(user), ['About', about_path]]
  end

  def project_navbar_links(project)
    explorable = project || (public_projects_peek.first unless multiple_public_projects?)

    links = []
    links << ['Explore', explore_project_path(explorable)] if explorable
    links << [project ? 'Switch project' : 'Projects', projects_path] if multiple_public_projects?
    links
  end

  def account_navbar_links(user)
    return [] unless user

    [['My Profile', user.username.present? ? user_profile_path(user.username) : my_profile_path],
     ['Subscriptions', subscriptions_path]]
  end
end
