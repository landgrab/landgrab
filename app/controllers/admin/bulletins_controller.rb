# frozen_string_literal: true

module Admin
  class BulletinsController < BaseController
    before_action :set_bulletin, only: %i[show edit update destroy preview send_test confirm]
    before_action :require_draft, only: %i[edit update destroy confirm]
    before_action :require_simple_content, only: %i[preview send_test]

    def index
      @bulletins = Bulletin.includes(:author, :posts).order(id: :desc).page(params[:page])
      @delivery_counts = delivery_counts(@bulletins)
    end

    def show
      @deliveries = @bulletin.deliveries.includes(:user).order(:id).page(params[:page]) if @bulletin.confirmed?
    end

    def new
      @bulletin = Bulletin.new
    end

    def edit; end

    def create
      @bulletin = Bulletin.new(bulletin_params)
      @bulletin.author = current_user

      if save_with_posts
        redirect_to admin_bulletin_path(@bulletin), notice: 'Bulletin was successfully created.'
      else
        render :new, status: :unprocessable_content
      end
    end

    def update
      if save_with_posts
        redirect_to admin_bulletin_path(@bulletin), notice: 'Bulletin was successfully updated.'
      else
        render :edit, status: :unprocessable_content
      end
    end

    def destroy
      @bulletin.destroy!
      redirect_to admin_bulletins_path, notice: 'Draft bulletin was deleted.'
    end

    # Shows the email exactly as the current admin would receive it
    def preview
      message = BulletinMailer.with(bulletin: @bulletin, user: current_user).bulletin.message
      render html: (message.html_part || message).body.decoded.html_safe, layout: false # rubocop:disable Rails/OutputSafety
    end

    # Emails the current admin a copy. Not recorded as a delivery.
    def send_test
      BulletinMailer.with(bulletin: @bulletin, user: current_user).bulletin.deliver_later
      redirect_to admin_bulletin_path(@bulletin), notice: "A test email is on its way to #{current_user.email}."
    end

    def confirm
      if BulletinConfirmationService.call(@bulletin)
        redirect_to admin_bulletin_path(@bulletin),
                    notice: "Bulletin confirmed. #{helpers.pluralize(@bulletin.deliveries.count, 'email')} queued for sending."
      else
        redirect_to admin_bulletin_path(@bulletin),
                    flash: { danger: "Not confirmed: #{@bulletin.errors.full_messages.to_sentence}" }
      end
    end

    helper_method :selectable_posts

    private

    def set_bulletin
      @bulletin = Bulletin.find_by_hashid!(params[:id])
    end

    def require_draft
      return unless @bulletin.confirmed?

      redirect_to admin_bulletin_path(@bulletin), flash: { danger: 'A confirmed bulletin cannot be changed.' }
    end

    def require_simple_content
      problems = @bulletin.content_problems
      return if problems.empty?

      redirect_to admin_bulletin_path(@bulletin), flash: { danger: problems.join(' ') }
    end

    # Posts are swapped in the same transaction as the other fields, so an invalid bulletin changes nothing.
    # Chosen posts that no longer exist make the bulletin invalid rather than being silently dropped.
    def save_with_posts
      saved = false
      Bulletin.transaction do
        @bulletin.assign_attributes(bulletin_params)
        posts, unknown_ids = selected_posts
        @bulletin.posts = posts
        saved = unknown_ids.empty? && @bulletin.save
        add_unknown_posts_error(unknown_ids) unless unknown_ids.empty?
        raise ActiveRecord::Rollback unless saved
      end
      saved
    end

    # Returns the chosen posts and the chosen ids that match no post
    def selected_posts
      hashids = Array(params.dig(:bulletin, :post_ids)).compact_blank.uniq
      found = hashids.index_with { |hashid| Post.find_by_hashid(hashid) }
      [found.values.compact, found.select { |_, post| post.nil? }.keys]
    end

    # Runs the other validations too, so every problem shows at once
    def add_unknown_posts_error(unknown_ids)
      @bulletin.valid?
      @bulletin.errors.add(:base, "#{helpers.pluralize(unknown_ids.size, 'selected post')} could not be found " \
                                  '(deleted since the form was loaded?). Reload the page and choose the posts again.')
    end

    # Every post, newest first, for the form's post picker (which can filter them by title)
    def selectable_posts
      Post.order(id: :desc).select(:id, :title, :published_at)
    end

    def delivery_counts(bulletins)
      counts = BulletinDelivery.where(deliverable: bulletins).group(:deliverable_id)
                               .pluck(:deliverable_id, Arel.sql('count(sent_at)'), Arel.sql('count(failed_at)'))
      counts.to_h { |bulletin_id, sent, failed| [bulletin_id, { sent:, failed: }] }
    end

    def bulletin_params
      params.expect(bulletin: [:subject, :intro, { images: [] }])
    end
  end
end
