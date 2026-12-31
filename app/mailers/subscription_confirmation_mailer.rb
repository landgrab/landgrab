# frozen_string_literal: true

class SubscriptionConfirmationMailer < ApplicationMailer
  helper :email
  helper :tiles

  layout 'styled_mailer'

  # SubscriptionConfirmationMailer.with(subscription:).confirmation
  def confirmation
    @subscription = params.fetch(:subscription)
    @subscriber = @subscription.subscriber
    @project = @subscription.project
    @tile = @subscription.tile
    @redeemer = @subscription.redeemer
    @next_step = next_step

    mail(to: @subscriber.email, subject: @project.subscription_confirmation_subject)
  end

  private

  # What is left for the subscriber to get going: nothing once a redeemer has a tile, or a gift invite awaits redemption
  def next_step
    if @redeemer.nil? then (:redeem if @subscription.redemption_invite.blank?)
    elsif @tile.present? then nil
    elsif @redeemer == @subscriber then :choose_tile
    else :redeemer_to_choose_tile
    end
  end
end
