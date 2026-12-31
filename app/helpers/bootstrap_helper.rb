# frozen_string_literal: true

module BootstrapHelper
  def active_navlink(title, href, klass = 'nav-link')
    if current_page?(href)
      link_to title, href, class: "#{klass} active", aria: { current: 'page' }
    else
      link_to title, href, class: klass
    end
  end

  # The Settings link covers every settings tab, not only the one it points to
  def settings_navlink
    tabs = [edit_profile_path, custom_edit_password_path, edit_notification_settings_path]
    return active_navlink('Settings', edit_profile_path) if current_page?(edit_profile_path) || tabs.none? { |path| current_page?(path) }

    link_to 'Settings', edit_profile_path, class: 'nav-link active', aria: { current: 'true' }
  end

  def bootstrap_alert(text, type = 'danger')
    capture do
      tag.div(class: "alert alert-#{type}", role: 'alert') do
        concat text
        concat yield if block_given?
      end
    end
  end
end
