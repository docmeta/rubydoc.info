module AlphaIndexable
  extend ActiveSupport::Concern

  included do
    before_action :set_alpha_index
  end

  def set_alpha_index
    @has_alpha_index = true
    # Searches span every library, so they must not be narrowed to a letter
    # (or to GitHub's "latest" listing).
    return if params[:q].present?

    @letter = params[:letter] || default_alpha_index
    @page_title = "#{@title} Index: #{@letter.upcase}" if @letter.present?
    set_alpha_index_collection
  end

  def default_alpha_index
    "a"
  end

  def set_alpha_index_collection
    @collection = @collection.where("lower(name) LIKE ?", "#{@letter.downcase}%") if @letter.present?
  end
end
