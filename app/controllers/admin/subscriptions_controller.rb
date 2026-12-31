# frozen_string_literal: true

module Admin
  class SubscriptionsController < BaseController
    before_action :set_subscription, only: %i[show edit refresh update]

    HASHID_PARAM_MODELS = { subscriber_id: User, redeemer_id: User, tile_id: Tile, project_id: Project }.freeze

    has_scope :with_stripe_status, as: :stripe_status, type: :array, allow_blank: true
    has_scope :with_stripe_id, as: :stripe_id
    has_scope :with_subscriber, as: :subscriber_id
    has_scope :with_redeemer, as: :redeemer_id
    has_scope :with_project, as: :project

    def index
      @subscriptions = apply_scopes(Subscription).all

      respond_to do |format|
        format.html do
          @subscriptions = @subscriptions.includes(:subscriber, :redeemer, :tile, :project).order(id: :desc).page(params[:page])
          render :index
        end
        format.csv do
          @subscriptions = @subscriptions.includes(:subscriber, :redeemer, :tile, :project).order(id: :desc)
          render_csv('subscriptions')
        end
      end
    end

    def show; end

    def edit; end

    def refresh
      StripeSubscriptionCreateOrRefreshJob.perform_now(@subscription.stripe_id)

      redirect_to admin_subscription_url(@subscription), notice: 'Subscription status was refreshed from Stripe.'
    end

    def update
      attributes = subscription_params
      unknown_ids = extract_unknown_ids(attributes)
      @subscription.assign_attributes(attributes)

      unknown_ids.each { |message| @subscription.errors.add(:base, message) }
      validate_new_tile_availability

      # Do not use `valid?` as that would clear any error added above
      if @subscription.errors.none? && @subscription.save
        reset_previous_tile_latest_subscription

        redirect_to admin_subscription_path(@subscription), notice: 'Subscription was successfully updated.'
      else
        render :edit, status: :unprocessable_content
      end
    end

    private

    def set_subscription
      @subscription = Subscription.find_by_hashid!(params[:id])
    end

    def subscription_params
      params.expect(subscription: HASHID_PARAM_MODELS.keys).to_h
    end

    # Swaps each given hashid for its record's id. One matching no record is removed (leaving the current value
    # alone, where it would otherwise be silently unlinked) and returned as an error message. Blank still unlinks.
    def extract_unknown_ids(attributes)
      HASHID_PARAM_MODELS.filter_map do |key, klass|
        hashid = attributes[key].to_s.strip
        next if hashid.blank?

        record = klass.find_by_hashid(hashid)
        if record
          attributes[key] = record.id
          next
        end

        attributes.delete(key)
        "#{Subscription.human_attribute_name(key)} not found: #{hashid}"
      end
    end

    def reset_previous_tile_latest_subscription
      return unless @subscription.previous_changes.key?(:tile_id)

      old_tile_id = @subscription.previous_changes.dig(:tile_id, 0)
      return if old_tile_id.nil?

      Tile.find(old_tile_id).reset_latest_subscription!
    end

    # Only a newly chosen tile is checked: the one already held is unavailable because of this subscription
    def validate_new_tile_availability
      return unless @subscription.will_save_change_to_tile_id?
      return if @subscription.tile.nil?
      return if @subscription.tile.available?(allow_cancelled: true)

      @subscription.errors.add(:tile, 'is unavailable; unlink other subscriptions from it first')
    end
  end
end
