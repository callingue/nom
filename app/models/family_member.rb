class FamilyMember < ApplicationRecord
  belongs_to :family
  belongs_to :user

  enum :role, { member: 0, chef: 1, admin: 2 }
end
