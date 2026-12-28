class Dish < ApplicationRecord
  belongs_to :category
  has_many :portions, dependent: :destroy

  validates :name, presence: true
end
