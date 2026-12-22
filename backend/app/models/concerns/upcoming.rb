module Upcoming
  extend ActiveSupport::Concern

  included do
    scope :shown_to, ->(user) { NewEras.open_to?(user) ? all : where(upcoming: false) }
  end
end
