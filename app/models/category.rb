class Category < ApplicationRecord
  belongs_to :family
  has_many :dishes

  validates :name, presence: true
end
