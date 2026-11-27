# Blocks on a draft's form: added from the types column, saved as they're typed, uploaded to, moved and removed.
class BlocksController < ApplicationController
  before_action :set_block, only: %i[ update destroy ]

  def create
    topic = Topic.where(draft: true).find(params[:topic_id])
    @block = topic.blocks.create!(type: Block.class_for(params[:type])&.name || raise(ActiveRecord::RecordNotFound))
  end

  def update
    if params[:position]
      @block.move_to(params[:position])
      head :no_content
    elsif @block.update(block_params)
      params.dig(:block, :new_files).present? ? render(:update) : head(:no_content)
    else
      head :unprocessable_entity
    end
  end

  def destroy
    @block.destroy!
  end

  private
    def set_block
      @block = Block.joins(:topic).where(topics: { draft: true }).find(params[:id])
    end

    def block_params
      params.require(:block).permit(:content, new_files: [], lines: %i[ text done first second ])
    end
end
