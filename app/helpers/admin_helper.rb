# frozen_string_literal: true

module AdminHelper
  # Spreadsheets treat a cell starting with one of these as a formula
  CSV_FORMULA_STARTS = ['=', '+', '-', '@', "\t", "\r"].freeze

  # Tile counts for the given plots in a single query, keyed by plot id (plots without tiles are absent)
  def plot_tile_counts(plots)
    Tile.where(plot_id: plots.map(&:id)).reorder(nil).group(:plot_id).count
  end

  # User counts for the given teams in a single query, keyed by team id (teams without users are absent)
  def team_user_counts(teams)
    User.where(team_id: teams.map(&:id)).group(:team_id).count
  end

  # A line for the CSV exports. Marked safe because ERB would otherwise HTML-escape quotes and ampersands.
  # Text is partly typed by users, so any which a spreadsheet would run as a formula gets a leading apostrophe.
  def csv_line(values)
    cells = values.map { |value| value.is_a?(String) && value.start_with?(*CSV_FORMULA_STARTS) ? "'#{value}" : value }

    CSV.generate_line(cells).html_safe # rubocop:disable Rails/OutputSafety
  end

  # An absolute link to an image for the CSV exports, from a stored attachment or an external URL
  def csv_image_url(source)
    source.is_a?(ActiveStorage::Attached) ? rails_blob_url(source) : source
  end

  # Days as a phrase, e.g. [3, 10, 30] as "3, 10 and 30 days"
  def reminder_days(days)
    "#{days.to_sentence(last_word_connector: ' and ')} days"
  end

  # When a record was created, and last updated if it has been since
  def admin_created_and_updated(record)
    created = record.created_at.to_fs(:admin_timestamp)
    return created if record.created_at == record.updated_at

    "#{created} (updated #{record.updated_at.to_fs(:admin_timestamp)})"
  end

  def admin_title(resource_or_model, prefix: nil, suffix: nil)
    cls = case resource_or_model
          when String
            resource_or_model
          when Class
            x = resource_or_model.model_name.human.titleize
            suffix.present? ? x : x.pluralize
          else
            hashid = resource_or_model.hashid
            resource_or_model.model_name.human.titleize
          end
    title "🕵 #{prefix} #{cls} #{hashid} #{suffix}".squish

    capture do
      concat "🕵 #{cls} #{suffix}"
      if hashid
        concat ' - '
        concat render_id(resource_or_model)
      end
    end
  end

  # Header row with the page title on the left and any actions (e.g. New/Edit buttons) on the right.
  def admin_page_header(title, &block)
    tag.div(class: 'd-flex justify-content-between align-items-center flex-wrap gap-2 mb-3') do
      concat tag.h1(title, class: 'mb-0')
      concat tag.div(capture(&block), class: 'd-flex gap-2') if block
    end
  end

  # Button-styled link to the new form for a model, e.g. admin_new_button(Post) => "New Post".
  def admin_new_button(model, label: nil, params: {}, small: false)
    label ||= "New #{model.model_name.human.titleize}"
    link_to label, new_polymorphic_path([:admin, model], params), class: admin_button_classes('btn-primary', small:)
  end

  # Button-styled link to the edit form for a record, e.g. admin_edit_button(@post) => "Edit Post".
  # Give `context` in lists, so screen readers can tell each row's button apart.
  def admin_edit_button(record, small: false, context: nil)
    text = ["Edit #{record.model_name.human.titleize}", (tag.span(context, class: 'visually-hidden') if context)]
    link_to safe_join(text.compact, ' '), edit_polymorphic_path([:admin, record]),
            class: admin_button_classes('btn-secondary', small:)
  end

  # A link to a record in the Stripe dashboard, e.g. stripe_dashboard_link('customers', 'cus_123')
  def stripe_dashboard_link(collection, stripe_id)
    link_to stripe_id, "#{ENV.fetch('STRIPE_DASHBOARD_URL')}/#{collection}/#{stripe_id}"
  end

  # Text for a link to a user, who may not have given a name
  def admin_user_name(user)
    user.full_name.presence || user.display_name
  end

  def render_id(obj)
    tag.code(obj.hashid, style: 'text-transform: none;')
  end

  private

  def admin_button_classes(variant, small:)
    ['btn', variant, ('btn-sm' if small)].compact.join(' ')
  end
end
