class Family < ApplicationRecord
  has_many :family_members
  has_many :users, through: :family_members
  has_many :categories

  validates :name, :invite_code, presence: true
end
