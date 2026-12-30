# frozen_string_literal: true

module FiltererHelper
  # Identify whether current page has custom filter(s) applied.
  def filtered?(*)
    filtered_params(*)
      .present?
  end

  def filtered_params(*)
    params
      .except(:action, :controller, :sort, :direction, :page, :utf8, :commit, :problem_id, :cols)
      .except(*)
      .compact_blank
  end

  def render_filter_text(key, title = nil, col: 2)
    title ||= key.to_s.humanize
    label = label_tag key, title, class: 'visually-hidden'
    input = text_field_tag key, params[key], class: 'form-control', placeholder: title

    tag.div(class: "col-sm-#{col}") do
      capture do
        concat label
        concat input
      end
    end
  end

  def render_filter_enum(enum_hash, key, size: 6, col: 2, include_blank: true)
    selected_result = params[key].is_a?(Array) ? params[key] : params[key]&.split(',')
    options = enum_hash.keys
    options.unshift('BLANK') if include_blank
    input = select_tag(key, options_for_select(options, selected_result), multiple: true, size: [options.length, size].min, include_blank: '[ Stripe Status ]', class: 'form-control')

    label = label_tag key, key.to_s.titleize, class: 'visually-hidden'

    tag.div(class: "col-sm-#{col}") do
      capture do
        concat label
        concat input
      end
    end
  end

  # Plot <option>s grouped by their project, for use in a plot <select>.
  def grouped_plot_options(selected = nil)
    option_groups_from_collection_for_select(Project.includes(:plots).order(:title), :plots, :title, :hashid, :title, selected)
  end

  # <option>s for choosing a user, ordered by name, with emails to tell apart people who share one
  def user_filter_options(users, selected = nil)
    options = users.order(:last_name, :first_name).map { |user| ["#{user.full_name} (#{user.email})", user.hashid] }
    options_for_select(options, selected)
  end

  # The filter form's button, joined by a link back to the unfiltered page once any filter is applied
  def render_filter_submit(col: 2)
    tag.div(class: "col-sm-#{col} d-flex gap-2") do
      safe_join([
                  button_tag('Filter', class: 'btn btn-primary flex-grow-1'),
                  (link_to('Clear', request.path, class: 'btn btn-outline-secondary') if filtered?)
                ])
    end
  end
end
