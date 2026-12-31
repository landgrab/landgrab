# frozen_string_literal: true

module Admin
  class UsersController < BaseController
    before_action :set_user, only: %i[show edit update]

    has_scope :with_first_name, as: :first_name
    has_scope :with_last_name, as: :last_name
    has_scope :with_email, as: :email
    has_scope :with_stripe_customer_id, as: :stripe_customer_id
    has_scope :with_team, as: :team
    has_scope :with_referrer, as: :referrer
    has_scope :can_view_post
    has_scope :redeemed_subscription_to_plot, type: :array, allow_blank: true

    def index
      @users = apply_scopes(User).includes(:team)

      respond_to do |format|
        format.html do
          @users = @users.includes(:subscriptions_subscribed, :subscriptions_redeemed)
          @users = @users.order(id: :desc).page(params[:page])
          render :index
        end
        format.csv { render_csv('users') }
      end
    end

    def show
      @trial_prices = Price.joins(:project).merge(Project.publicly_listed).includes(:project).order('projects.title', :title)
      @trial_promo_codes = PromoCode.where.not(free_trial_days: nil).order(:code)
      @trial_referral_url = trial_referral_url
    end

    def edit; end

    def update
      # Assign everything first, so a form shown again after an error keeps what was typed
      @user.assign_attributes(user_params_for_update)
      assign_referrer

      # Do not use `valid?` as that would clear any error added above
      if @user.errors.none? && @user.save
        redirect_to admin_user_path(@user), notice: 'User was successfully updated.'
      else
        render :edit, status: :unprocessable_content
      end
    end

    private

    # A link for the user to share that offers a free trial in their name; nothing is stored
    def trial_referral_url
      price = Price.find_by_hashid(params[:trial_price].to_s.upcase)
      promo_code = @trial_promo_codes.find_by(code: params[:trial_code])
      return unless price && promo_code

      checkout_checkout_url(price: price.hashid, code: promo_code.code, referrer: @user.referral_token)
    end

    def set_user
      @user = User.find_by_hashid!(params[:id])
    end

    def user_params_for_update
      params.expect(user: %i[first_name last_name username website_url website_title team_id])
    end

    def assign_referrer
      return unless params[:user].key?(:referrer_id)

      referrer_hashid = params[:user][:referrer_id].strip

      if referrer_hashid.blank?
        @user.referrer = nil
      else
        referrer = User.find_by_hashid(referrer_hashid)
        if referrer.nil?
          @user.errors.add(:base, "Referrer not found: #{referrer_hashid}")
        elsif referrer == @user
          @user.errors.add(:base, 'A user cannot be their own referrer')
        else
          @user.referrer = referrer
        end
      end
    end
  end
end
