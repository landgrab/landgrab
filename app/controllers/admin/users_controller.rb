# frozen_string_literal: true

module Admin
  class UsersController < ApplicationController
    before_action :check_admin
    before_action :set_user, only: %i[show edit update]

    def index
      @users = filtered_users.includes(:team)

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

    def filtered_users
      users = User.all
      users = filter_by_name(users)
      users = filter_by_email(users)
      users = filter_by_stripe_id(users)
      users = filter_by_team(users)
      users = filter_by_referrer(users)
      users = filter_by_post_viewer(users)
      filter_by_redeemed_subscription_to_plot(users)
    end

    def filter_by_name(users)
      users = users.where('users.first_name ILIKE ?', User.contains_pattern(params[:first_name])) if params[:first_name].present?
      users = users.where('users.last_name ILIKE ?', User.contains_pattern(params[:last_name])) if params[:last_name].present?
      users
    end

    def filter_by_email(users)
      users = users.where('users.email ILIKE ?', User.contains_pattern(params[:email])) if params[:email].present?
      users
    end

    def filter_by_stripe_id(users)
      users = users.where(users: { stripe_customer_id: params[:stripe_customer_id] }) if params[:stripe_customer_id].present?
      users
    end

    def filter_by_team(users)
      users = users.where(team_id: Team.find_by_hashid!(params[:team]).id) if params[:team].present?
      users
    end

    def filter_by_referrer(users)
      users = users.where(referrer_id: User.decode_id(params[:referrer])) if params[:referrer].present?
      users
    end

    def filter_by_post_viewer(users)
      return users if params[:can_view_post].blank?

      users.where(id: Post.find_by_hashid!(params[:can_view_post]).viewers.select(:id))
    end

    def filter_by_redeemed_subscription_to_plot(users)
      return users if params[:redeemed_subscription_to_plot].nil?

      plot_ids = params[:redeemed_subscription_to_plot].map { |x| Plot.decode_id(x) }
      users.joins(subscriptions_redeemed: { tile: :plot })
           .where(subscriptions_redeemed: { stripe_status: %i[active trialing] })
           .where(plots: { id: plot_ids })
           .distinct
    end
  end
end
