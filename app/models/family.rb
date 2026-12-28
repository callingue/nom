class Family < ApplicationRecord
  validates :name, :invite_code, presence: true
  has_many :family_members
  has_many :users, through: :family_members
end
