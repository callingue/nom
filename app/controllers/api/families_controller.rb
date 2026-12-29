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

    def join
      invite_code = request.request_parameters["invite_code"]
      unless invite_code.is_a?(String) && invite_code.present? && !invite_code.include?("\0")
        return render json: { error: { code: "invalid_invite_code" } }, status: :unprocessable_content
      end

      membership = Family.transaction do
        family = Family.lock("FOR KEY SHARE").find_by(invite_code: invite_code)
        next unless family

        family.family_members.find_or_create_by!(user: current_user) do |new_membership|
          new_membership.role = :member
        end
      end
      return head :not_found unless membership

      render json: { family: family_payload(membership) }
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
