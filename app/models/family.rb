class Family < ApplicationRecord
  has_many :family_members
  has_many :users, through: :family_members
  has_many :categories
  has_many :modifier_groups

  validates :name, :invite_code, presence: true
end
