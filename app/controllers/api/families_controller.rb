require "securerandom"

module Api
  class FamiliesController < AuthenticatedController
    def index
      memberships = current_user.family_members.includes(:family).order(:family_id)

      render json: { families: memberships.map { |membership| family_payload(membership) } }
    end

    def create
      name = request.request_parameters["name"]
      unless name.is_a?(String) && name.present? && !name.include?("\0")
        return render json: { error: { code: "invalid_family_name" } }, status: :unprocessable_content
      end

      membership = Family.transaction(requires_new: true) do
        family = Family.create!(name: name.strip, invite_code: SecureRandom.urlsafe_base64(18))
        family.family_members.create!(user: current_user, role: :admin)
      end

      render json: { family: family_payload(membership) }, status: :created
    end

    private

    def family_payload(membership)
      family = membership.family
      payload = { id: family.id, name: family.name, role: membership.role }
      return payload unless membership.admin?

      payload.merge(invite_code: family.invite_code, invite_url: ::Telegram::InviteLink.call(invite_code: family.invite_code))
    end
  end
end
