# frozen_string_literal: true

class StaticPagesController < ApplicationController
  skip_before_action :authenticate_user!, only: %i[about debug support homepage explore]

  def about
    log_event_mixpanel('About Page', { authed: user_signed_in? })
  end

  def support
    log_event_mixpanel('Support Page', { authed: user_signed_in? })
  end

  # With a single public project the platform is that project; with several, people choose one
  def homepage
    log_event_mixpanel('Home Page', { authed: user_signed_in? })
    projects = Project.where(public: true).order(:id).limit(2).to_a

    return redirect_to project_path(projects.first) if projects.one?

    redirect_to projects_path if projects.many?
  end

  def my_tile
    log_event_mixpanel('My Tile Shortcut', { authed: true })

    subs = current_user.subscriptions_subscribed
    if subs.none?
      redirect_to root_path,
                  alert: "You don't have a subscription yet"
    elsif subs.usable.none?
      redirect_to subscriptions_path,
                  alert: 'Your subscription is not active'
    elsif subs.usable.joins(:tile).none?
      redirect_to subscriptions_path,
                  alert: "You're subscribed, but haven't chosen a tile yet!"
    else
      subs_with_tile = subs.usable.joins(:tile)
      if subs_with_tile.size > 1
        redirect_to subscriptions_path,
                    notice: "You've got multiple active tile subscriptions; choose one to view below."
      else
        redirect_to tile_path(subs_with_tile.first.tile)
      end
    end
  end

  # Exploring happens within a project, so send people there (or let them choose one)
  def explore
    log_event_mixpanel('Explore Page', { authed: user_signed_in? })
    projects = Project.where(public: true)

    return redirect_to root_url, flash: { danger: 'No projects exist yet so nothing to explore!' } if projects.none?

    redirect_to projects.one? ? explore_project_path(projects.first) : projects_path
  end

  def debug; end
end
