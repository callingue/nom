class Dish < ApplicationRecord
  belongs_to :category
  has_many :portions, dependent: :destroy
  has_many :dish_modifier_groups, dependent: :destroy
  has_many :modifier_groups, through: :dish_modifier_groups

  validates :name, presence: true
end
