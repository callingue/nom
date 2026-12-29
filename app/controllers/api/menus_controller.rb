module Api
  class MenusController < AuthenticatedController
    def show
      membership = current_user.family_members.includes(:family).find_by(family_id: params[:family_id])
      return head :not_found unless membership

      render json: FamilyMenuSerializer.new(membership.family)
    end
  end
end
