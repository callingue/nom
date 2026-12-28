class Family < ApplicationRecord
  validates :name, :invite_code, presence: true
end
