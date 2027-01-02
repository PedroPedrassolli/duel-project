module ShownByEra
  extend ActiveSupport::Concern

  included do
    scope :shown_to, ->(user) { where(era: VrainsEra.eras(user)) }
  end
end
