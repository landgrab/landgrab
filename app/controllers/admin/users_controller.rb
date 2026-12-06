# frozen_string_literal: true

module Admin
  class UsersController < ApplicationController
    before_action :check_admin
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

    def show; end

    def edit; end

    def update
      assign_referrer
      if @user.errors.none? && @user.update(user_params_for_update)
        redirect_to admin_user_path(@user), notice: 'User was successfully updated.'
      else
        render :edit
      end
    end

    private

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
