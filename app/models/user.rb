class User < ApplicationRecord
  validates :telegram_id, presence: true, uniqueness: true
  validates :first_name, presence: true
  has_many :family_members
  has_many :families, through: :family_members
end
