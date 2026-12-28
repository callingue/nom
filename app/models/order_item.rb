class OrderItem < ApplicationRecord
  belongs_to :order
  belongs_to :dish, optional: true

  validates :dish_name_snapshot, presence: true
end
