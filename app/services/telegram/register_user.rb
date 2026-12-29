module Telegram
  class RegisterUser
    class InvalidProfile < StandardError; end

    def initialize(profile)
      @profile = profile
    end

    def call
      telegram_id = @profile.fetch("id")

      User.find_or_create_by!(telegram_id: telegram_id) do |user|
        first_name = profile_text("first_name")
        raise InvalidProfile if first_name.blank?

        user.assign_attributes(first_name: first_name, username: profile_text("username"), avatar_url: profile_text("photo_url"))
      end
    rescue ActiveRecord::RecordInvalid => error
      raise unless error.record.errors.of_kind?(:telegram_id, :taken)

      # A concurrent insert can cause the uniqueness validation to fail before this request inserts.
      User.find_by!(telegram_id: telegram_id)
    end

    private

    def profile_text(key)
      value = @profile[key]
      return if value.nil?
      return value if value.is_a?(String) && !value.include?("\0")

      raise InvalidProfile
    end
  end
end
