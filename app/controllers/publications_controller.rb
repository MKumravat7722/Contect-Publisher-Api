class PublicationsController < ApplicationController
  before_action :authenticate_user
  before_action :find_publication, only: [:show, :update, :destroy]

  def index
    render json: @current_user.publications.active, status: :ok
  end

  def create
    item = @current_user.publications.build(publication_params)

    if item.save
      render json: item, status: :created
    else
      render json: { errors: item.errors.full_messages }, status: :unprocessable_entity
    end
  end

  def show
    render json: @publication, status: :ok
  end

  def update

    if @publication.update(publication_params)
      render json: @publication
    else
      render json: { errors: @publication.errors.full_messages }, status: :unprocessable_entity
    end
  end

  def destroy
    @publication.update(deleted_at: Time.current)
    render json: { message: "Publication moved to trash" }
  end

  def search
    return render json: { error: "params query can't be empty" }, status: :bad_request if params[:query].empty?

    results = @current_user.publications.active.where("title ILIKE ?", "%#{params[:query]}%")

    if results.any?
      render json: results
    else
      render json: { message: "No matching results" }
    end
  end

  def filter
    status = params[:status]

    unless Publication::STATUSES.include?(status)
      return render json: { error: "Invalid status" }, status: :bad_request
    end

    items = @current_user.publications.active.where(status: status)
    render json: items, status: :ok
  end

  def bulk_delete
    ids = params[:ids]
    if ids.blank? || !ids.is_a?(Array)
      return render json: { error: "Invalid or missing ids" }, status: :bad_request
    end
  
    items = @current_user.publications.active.where(id: ids)
  
    if items.empty?
      return render json: { error: "No matching publications found" }, status: :not_found
    end
  
    items.update_all(deleted_at: Time.current)
  
    render json: { message: "Items moved to trash", count: items.size }
  end

  def undo_delete
    ids = JSON.parse(params[:ids])

    items = @current_user.publications.where(id: ids).where.not(deleted_at: nil)

    if items.empty?
      return render json: { error: "No items to restore" }, status: :not_found
    end

    @current_user.publications.where(id: ids).update_all(deleted_at: nil)

    render json: { message: "Items restored", count: ids.size }
  end

  private

  def find_publication
    @publication = @current_user.publications.active.find_by(id: params[:id])

    unless @publication
      return render json: { error: "Publication not found" }, status: :not_found
    end
  end

  def publication_params
    params.permit(:title, :content, :status)
  end
end
