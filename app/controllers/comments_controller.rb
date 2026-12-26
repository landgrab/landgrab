# frozen_string_literal: true

class CommentsController < ApplicationController
  before_action :set_comment, only: %i[update destroy]
  before_action :set_post, only: :create

  def create
    # Holding a shared access link is not enough: it only grants reading the post
    unless @post.viewable_by?(current_user)
      redirect_to post_path(@post), flash: { danger: 'You need to be subscribed to an associated tile to comment on this post.' }
      return
    end

    @comment = current_user.comments_authored.build(comment_params.merge(post: @post))

    if @comment.save
      redirect_to post_path(@comment.post), notice: 'Comment was successfully created.'
    else
      redirect_to post_path(@comment.post), flash: { danger: invalid_comment_message }
    end
  end

  def update
    if @comment.update(comment_params)
      redirect_to post_path(@comment.post), notice: 'Comment was updated.'
    else
      redirect_to post_path(@comment.post), flash: { danger: invalid_comment_message }
    end
  end

  def destroy
    @comment.destroy!

    redirect_to post_path(@comment.post), notice: 'Comment was deleted.'
  end

  private

  def set_comment
    @comment = current_user.comments_authored.find_by_hashid!(params[:id])
  end

  def set_post
    @post = Post.find_by_hashid!(params.expect(comment: [:post_id])[:post_id])
  end

  def invalid_comment_message
    "Comment could not be saved: #{@comment.errors.full_messages.to_sentence}."
  end

  # post_id is deliberately not permitted: it's only used (by set_post) to choose the post on create
  def comment_params
    params.expect(comment: %i[text public])
  end
end
