class User < ApplicationRecord
  validates :telegram_id, presence: true, uniqueness: true
  validates :first_name, presence: true

  has_many :family_members
  has_many :families, through: :family_members
  has_many :placed_orders, class_name: "Order", foreign_key: :customer_id, inverse_of: :customer
  has_many :assigned_orders, class_name: "Order", foreign_key: :chef_id, inverse_of: :chef
end
