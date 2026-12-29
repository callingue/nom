module Api
  class RegistrationsController < TelegramAuthenticatedController
    def create
      user = ::Telegram::RegisterUser.new(telegram_user).call
      render json: UserSerializer.new(user)
    rescue ::Telegram::RegisterUser::InvalidProfile
      render json: { error: { code: "invalid_telegram_profile" } }, status: :unprocessable_content
    end
  end
end
