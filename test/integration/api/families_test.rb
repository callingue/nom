require "test_helper"
require_relative "../../support/telegram_request_helpers"

module Api
  class FamiliesTest < ActionDispatch::IntegrationTest
    include TelegramRequestHelpers

    setup do
      @user = User.create!(telegram_id: 4_000_000_010, first_name: "Анна")
    end

    test "lists only the current user's families with their membership roles" do
      first_family = Family.create!(name: "Первая семья", invite_code: "families-test-first")
      second_family = Family.create!(name: "Вторая семья", invite_code: "families-test-second")
      other_family = Family.create!(name: "Другая семья", invite_code: "families-test-other")
      other_user = User.create!(telegram_id: 4_000_000_011, first_name: "Иван")
      @user.family_members.create!(family: first_family, role: :chef)
      @user.family_members.create!(family: second_family, role: :member)
      other_user.family_members.create!(family: other_family, role: :admin)

      get api_families_path, headers: authorization_header(@user.telegram_id)

      assert_response :ok
      assert_equal(
        { "families" => [
          { "id" => first_family.id, "name" => first_family.name, "role" => "chef" },
          { "id" => second_family.id, "name" => second_family.name, "role" => "member" }
        ] },
        response.parsed_body
      )
    end

    test "returns an empty list for a user without memberships" do
      get api_families_path, headers: authorization_header(@user.telegram_id)

      assert_response :ok
      assert_equal({ "families" => [] }, response.parsed_body)
    end

    test "requires Telegram authentication" do
      get api_families_path

      assert_response :unauthorized
    end
  end
end
