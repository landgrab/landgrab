# frozen_string_literal: true

class CommentsController < ApplicationController
  before_action :set_comment, only: %i[update destroy]

  def create
    @comment = current_user.comments_authored.build(comment_params)

    if @comment.save
      redirect_to post_path(@comment.post), notice: 'Comment was successfully created.'
    else
      respond_to_invalid_comment
    end
  end

  def update
    if @comment.update(comment_params)
      redirect_to post_path(@comment.post), notice: 'Comment was updated.'
    else
      respond_to_invalid_comment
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

  def respond_to_invalid_comment
    if @comment.post
      redirect_to post_path(@comment.post), flash: { danger: invalid_comment_message }
    else
      render plain: invalid_comment_message, status: :unprocessable_content
    end
  end

  def invalid_comment_message
    "Comment could not be saved: #{@comment.errors.full_messages.to_sentence}."
  end

  def comment_params
    params.expect(comment: %i[post_id text public]).tap do |tmp|
      tmp[:post_id] = Post.decode_id(tmp[:post_id])
    end
  end
end
