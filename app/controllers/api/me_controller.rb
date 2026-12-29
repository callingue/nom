module Api
  class MeController < AuthenticatedController
    def show
      render json: current_user.as_json(only: %i[ id telegram_id first_name username avatar_url ])
    end
  end
end
