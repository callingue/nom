module Api
  class FamiliesController < AuthenticatedController
    def index
      memberships = current_user.family_members.includes(:family).order(:family_id)

      families = memberships.map do |membership|
        { id: membership.family_id, name: membership.family.name, role: membership.role }
      end

      render json: { families: families }
    end
  end
end
