# frozen_string_literal: true

module Admin
  class RedemptionInvitesController < BaseController
    include RedemptionInviteEmailing

    before_action :set_redemption_invite, only: %i[edit update]
    before_action :reject_if_redeemed, only: %i[edit update]

    def index
      @redemption_invites = RedemptionInvite.includes(subscription: %i[subscriber redeemer])

      respond_to do |format|
        format.html do
          @redemption_invites = @redemption_invites.order(id: :desc).page(params[:page])
          render :index
        end
        format.csv { render_csv('redemption_invites') }
      end
    end

    def edit; end

    def create
      @redemption_invite = RedemptionInvite.new(redemption_invite_params_for_create)
      return render_not_found if @redemption_invite.subscription.nil?
      return reject_if_redeemed if @redemption_invite.subscription.redeemed?

      if @redemption_invite.save
        queue_redemption_invite_email if @redemption_invite.recipient_email.present?
        redirect_to admin_subscription_path(@redemption_invite.subscription), notice: 'Invite was successfully created.'
      else
        redirect_to admin_subscription_path(@redemption_invite.subscription),
                    flash: { danger: "Failed: #{@redemption_invite.errors.full_messages.join(', ')}" }
      end
    end

    def update
      if @redemption_invite.update(redemption_invite_params_for_update)
        redirect_to admin_subscription_path(@redemption_invite.subscription), notice: reset_token_and_send_email_if_changed
      else
        render :edit, status: :unprocessable_content
      end
    end

    private

    def set_redemption_invite
      @redemption_invite = RedemptionInvite.find_by_hashid!(params[:id])
    end

    def reject_if_redeemed
      return unless @redemption_invite.subscription.redeemed?

      redirect_to admin_subscription_path(@redemption_invite.subscription), flash: { danger: ALREADY_REDEEMED_MESSAGE }
    end

    def redemption_invite_params_for_create
      params.expect(redemption_invite: %i[subscription_id recipient_name recipient_email]).tap do |tmp|
        tmp[:subscription_id] = Subscription.decode_id(tmp[:subscription_id])
      end
    end

    def redemption_invite_params_for_update
      params.expect(redemption_invite: %i[recipient_name recipient_email])
    end
  end
end
