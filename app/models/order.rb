class Order < ApplicationRecord
  belongs_to :family
  belongs_to :customer, class_name: "User", inverse_of: :placed_orders
  belongs_to :chef, class_name: "User", inverse_of: :assigned_orders, optional: true
  has_many :order_items

  enum :status, { pending: 0, cooking: 1, ready: 2, cancelled: 3 }
end
