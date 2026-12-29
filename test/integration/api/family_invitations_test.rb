require "test_helper"
require_relative "../../support/telegram_request_helpers"

module Api
  class FamilyInvitationsTest < ActionDispatch::IntegrationTest
    include TelegramRequestHelpers

    setup do
      @user = User.create!(telegram_id: 4_000_000_081, first_name: "Анна")
      @family = Family.create!(name: "Семья", invite_code: "family-invitations-code")
    end

    test "joins as a member and returns the same membership on a repeat request" do
      other_user = User.create!(telegram_id: 4_000_000_082, first_name: "Иван")

      assert_difference "FamilyMember.count", 1 do
        post_invitation(role: "admin", user_id: other_user.id)
      end

      assert_response :ok
      membership = @family.family_members.sole
      assert_equal @user.id, membership.user_id
      assert membership.member?
      payload = { "family" => { "id" => @family.id, "name" => @family.name, "role" => "member" } }
      assert_equal payload, response.parsed_body

      assert_no_difference "FamilyMember.count" do
        post_invitation
      end

      assert_response :ok
      assert_equal membership.id, @family.family_members.reload.sole.id
      assert_equal payload, response.parsed_body
    end

    test "opening an invitation again preserves an existing admin role" do
      membership = @family.family_members.create!(user: @user, role: :admin)

      assert_no_difference "FamilyMember.count" do
        post_invitation
      end

      assert_response :ok
      assert_equal "admin", response.parsed_body.dig("family", "role")
      assert membership.reload.admin?
    end

    test "a newly registered Telegram user can join a family using its generated code" do
      post api_families_path, params: { name: "Новая семья" }, headers: authorization_header(@user.telegram_id), as: :json
      assert_response :created
      invited_family = response.parsed_body.fetch("family")

      guest_telegram_id = 4_000_000_083
      guest_headers = authorization_header(guest_telegram_id, user_attributes: { first_name: "Гость" })
      post api_telegram_login_path, headers: guest_headers
      assert_response :ok

      post api_join_family_path, params: { invite_code: invited_family.fetch("invite_code") }, headers: guest_headers, as: :json
      assert_response :ok
      assert_equal invited_family.values_at("id", "name") + [ "member" ],
        response.parsed_body.fetch("family").values_at("id", "name", "role")
      guest = User.find_by!(telegram_id: guest_telegram_id)
      assert guest.family_members.find_by!(family_id: invited_family.fetch("id")).member?
    end

    test "rejects unauthenticated requests and invalid or unknown codes" do
      assert_no_difference "FamilyMember.count" do
        post api_join_family_path, params: { invite_code: @family.invite_code }, as: :json
        assert_response :unauthorized

        post_invitation(invite_code: " ")
        assert_response 422
        assert_equal "invalid_invite_code", response.parsed_body.dig("error", "code")

        post_invitation(invite_code: "unknown-code")
        assert_response :not_found
      end
    end

    private

    def post_invitation(**attributes)
      post api_join_family_path, params: { invite_code: @family.invite_code }.merge(attributes),
        headers: authorization_header(@user.telegram_id), as: :json
    end
  end
end
