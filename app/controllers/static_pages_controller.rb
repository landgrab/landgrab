# frozen_string_literal: true

class StaticPagesController < ApplicationController
  skip_before_action :authenticate_user!, only: %i[about support homepage explore]

  def about
    log_event_mixpanel('About Page', { authed: user_signed_in? })
  end

  def support
    log_event_mixpanel('Support Page', { authed: user_signed_in? })
  end

  # With a single public project the platform is that project; with several, people choose one
  def homepage
    log_event_mixpanel('Home Page', { authed: user_signed_in? })
    projects = Project.publicly_listed.order(:id).limit(2).to_a

    # People often arrive with a message, such as "Logged in successfully.", which the onward redirect would drop
    flash.keep if projects.any?

    return redirect_to project_path(projects.first) if projects.one?

    redirect_to projects_path if projects.many?
  end

  def my_tile
    log_event_mixpanel('My Tile Shortcut', { authed: true })

    # Includes subscriptions redeemed by the user, so people given a tile as a gift find it too
    subs = current_user.associated_subscriptions
    return redirect_to root_path, alert: "You don't have a subscription yet" unless subs.exists?

    usable = subs.usable.includes(:tile).to_a
    return redirect_to subscriptions_path, alert: 'Your subscription is not active' if usable.empty?

    with_tile = usable.select(&:tile)
    case with_tile.size
    when 0
      redirect_to subscriptions_path, alert: "You're subscribed, but haven't chosen a tile yet!"
    when 1
      redirect_to tile_path(with_tile.first.tile)
    else
      redirect_to subscriptions_path, notice: "You've got multiple active tile subscriptions; choose one to view below."
    end
  end

  # Exploring happens within a project, so send people there (or let them choose one)
  def explore
    log_event_mixpanel('Explore Page', { authed: user_signed_in? })
    projects = Project.publicly_listed

    return redirect_to root_url, flash: { danger: 'No projects exist yet so nothing to explore!' } if projects.none?

    redirect_to projects.one? ? explore_project_path(projects.first) : projects_path
  end
end
