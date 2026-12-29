module Api
  class MeController < AuthenticatedController
    def show
      render json: UserSerializer.new(current_user)
    end
  end
end
