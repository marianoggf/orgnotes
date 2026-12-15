# Blocks on a draft's form: added from the + between parts or at the end (a picture, a video or an audio with its file, one block each;
# documents with theirs, in one), saved as they're typed, uploaded to, moved and removed. Every change shows on the
# others' forms open on the card too (decision 129).
class BlocksController < ApplicationController
  before_action :set_block, only: %i[ update destroy ]

  def create
    topic = Topic.where(draft: true).find(params[:topic_id])
    type = Block.class_for(params[:type]) || raise(ActiveRecord::RecordNotFound)
    @blocks =
      if type.one_file? then type.create_one_per_file(topic, params[:files])
      elsif type.shape == :files then type.create_with_files(topic, params[:files])
      else [ topic.blocks.create!(type: type.name) ]
      end
    Block.insert_at(@blocks, params[:position]) if params[:position].present?
    @blocks.each { |block| topic.show_editors_block(block.reload) }
  end

  def update
    if params[:position]
      @block.move_to(params[:position])
      @block.topic.remove_editors_block(@block)
      @block.topic.show_editors_block(@block)
      head :no_content
    elsif @block.update(block_params)
      @block.topic.redraw_editors_block(@block)
      params.dig(:block, :new_files).present? ? render(:update) : head(:no_content)
    else
      head :unprocessable_entity
    end
  end

  def destroy
    @block.destroy!
    @block.topic.remove_editors_block(@block)
  end

  private
    def set_block
      @block = Block.joins(:topic).where(topics: { draft: true }).find(params[:id])
    end

    def block_params
      params.require(:block).permit(:content, new_files: [], lines: %i[ text done first second ])
    end
end
