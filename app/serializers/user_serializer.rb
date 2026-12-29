class UserSerializer
  def initialize(user)
    @user = user
  end

  def as_json(*)
    @user.as_json(only: %i[ id telegram_id first_name username avatar_url ])
  end
end
