# frozen_string_literal: true

# Makes the links to uploaded files in saved Markdown relative (and in the redirect form), so that they don't
# depend on the site's domain and can be switched to the proxy form when rendered. A link is only changed if
# this app recognises the file, so links to another site's uploads are left alone, as are bare URLs written
# as text (a relative one would no longer become a link).
class RelativeFileLinksService
  Change = Data.define(:label, :links)

  FILE_LINK = %r{
    (?<opening>\]\(\s*<?|(?:src|href)=["']|^\ {0,3}\[[^\]\n]+\]:\s*<?)
    (?<url>(?:https?:)?//[^/\s"'()<>]+/rails/active_storage/(?<kind>blobs|representations)/(?:(?:redirect|proxy)/)?
      (?<signed_id>[^/\s"'()<>]+)/(?<rest>[^\s"'()<>]+))
  }x

  class << self
    # Each changed field, with the links replaced in it. Nothing is saved unless apply is true.
    def call(apply:)
      markdown_fields.flat_map do |model, attributes|
        model.find_each.flat_map { |record| process(record, attributes, apply) }
      end
    end

    private

    def markdown_fields
      {
        Bulletin => %i[intro],
        Plot => %i[description],
        Post => %i[preview body],
        Project => %i[description welcome_text subscriber_benefits tile_reminder_body redemption_reminder_body
                      subscription_confirmation_body],
        Team => %i[description]
      }
    end

    def process(record, attributes, apply)
      updates = {}
      changes = attributes.filter_map do |attribute|
        links = []
        text = relativise(record[attribute].to_s, links)
        next if links.empty?

        updates[attribute] = text
        Change.new(label: "#{record.class.name} #{record.id} #{attribute}", links:)
      end

      # Skips validations so that an unrelated problem with a record can't stop its links being fixed
      record.update_columns(updates) if apply && updates.any? # rubocop:disable Rails/SkipsModelValidations
      changes
    end

    def relativise(text, links)
      text.gsub(FILE_LINK) do
        match = Regexp.last_match
        next match.to_s unless ActiveStorage::Blob.find_signed(match[:signed_id])

        links << match[:url]
        "#{match[:opening]}/rails/active_storage/#{match[:kind]}/redirect/#{match[:signed_id]}/#{match[:rest]}"
      end
    end
  end
end
