class ModifierGroup < ApplicationRecord
  belongs_to :family
  has_many :dish_modifier_groups
  has_many :dishes, through: :dish_modifier_groups

  validates :name, presence: true
end
