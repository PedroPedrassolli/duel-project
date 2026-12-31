class BanlistEntry < ApplicationRecord
  belongs_to :banlist
  belongs_to :card

  scope :in_force, ->(vrains) { where(banlist: Banlist.in_force(vrains)) }

  enum :status, { forbidden: "forbidden", limited: "limited", semi_limited: "semi_limited" }, validate: true
end
