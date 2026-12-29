module Api
  class AuthenticatedController < TelegramAuthenticatedController
    before_action :load_current_user

    private

    attr_reader :current_user

    def load_current_user
      @current_user = User.find_by(telegram_id: telegram_user.fetch("id"))
      head :not_found unless current_user
    end
  end
end
