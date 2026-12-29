module Api
  class AuthenticatedController < ApplicationController
    before_action :prevent_caching
    before_action :authenticate_telegram_user

    rescue_from ::Telegram::InitDataVerifier::InvalidData, with: :reject_invalid_init_data

    private

    attr_reader :current_user

    def prevent_caching
      response.headers["Cache-Control"] = "no-store"
    end

    def authenticate_telegram_user
      scheme, init_data = request.authorization.to_s.split(" ", 2)
      raise ::Telegram::InitDataVerifier::InvalidData unless scheme&.casecmp?("tma")

      telegram_user = ::Telegram::InitDataVerifier.call(
        init_data: init_data,
        bot_token: ENV.fetch("TELEGRAM_BOT_TOKEN")
      )

      @current_user = User.find_by(telegram_id: telegram_user.fetch("id"))
      head :not_found unless current_user
    end

    def reject_invalid_init_data
      response.headers["WWW-Authenticate"] = "tma"
      head :unauthorized
    end
  end
end
