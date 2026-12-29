module Api
  class MeController < ApplicationController
    def show
      response.headers["Cache-Control"] = "no-store"

      scheme, init_data = request.authorization.to_s.split(" ", 2)
      raise ::Telegram::InitDataVerifier::InvalidData unless scheme&.casecmp?("tma")

      telegram_user = ::Telegram::InitDataVerifier.call(
        init_data: init_data,
        bot_token: ENV.fetch("TELEGRAM_BOT_TOKEN")
      )

      user = User.find_by(telegram_id: telegram_user.fetch("id"))
      return head :not_found unless user

      render json: user.as_json(only: %i[ id telegram_id first_name username avatar_url ])
    rescue ::Telegram::InitDataVerifier::InvalidData
      response.headers["WWW-Authenticate"] = "tma"
      head :unauthorized
    end
  end
end
