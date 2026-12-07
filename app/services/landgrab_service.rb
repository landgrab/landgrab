# frozen_string_literal: true

class LandgrabService
  SOURCE_CODE_REPO_URL = 'https://github.com/landgrab/landgrab'

  class << self
    def attachments_enabled?
      active_storage_service_provider.present?
    end

    def active_storage_service_provider
      ENV.fetch('ACTIVE_STORAGE_SERVICE_PROVIDER', nil)&.downcase&.to_sym
    end

    def email_from_address
      ENV.fetch('EMAIL_FROM_ADDRESS', 'landgrab@example.com')
    end

    # Who the sender is, shown in the footer of bulletin emails (UK PECR requires the sender's identity)
    def email_organisation_name
      ENV.fetch('EMAIL_ORGANISATION_NAME') { ENV.fetch('SITE_TITLE', 'Landgrab') }
    end

    def email_postal_address
      ENV.fetch('EMAIL_POSTAL_ADDRESS', '1 Example Street, London, EX1 1AA')
    end
  end
end
