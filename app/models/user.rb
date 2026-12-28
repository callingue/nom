class User < ApplicationRecord
  validates :telegram_id, presence: true, uniqueness: true
  validates :first_name, presence: true
end
