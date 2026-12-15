class WebVital < ApplicationRecord
  DEVICES = %w[mobile desktop].freeze
  TIMES = %w[lcp inp fcp ttfb].freeze
  METRICS = %w[lcp inp cls fcp ttfb].freeze
  MAX_MS = 60_000
  MAX_CLS = 10
  ROUTE = %r{\A/[a-z0-9/:*_-]{0,79}\z}
  NAVIGATIONS = %w[navigate reload back-forward back-forward-cache prerender restore].freeze
  PARTS = %w[ttfb_wait ttfb_dns ttfb_connection ttfb_request lcp_load_delay lcp_load_time lcp_render].freeze
  TARGETS = %w[lcp_target cls_target].freeze
  MAX_TARGET = 120

  validates :device, inclusion: { in: DEVICES }
  validates :route, format: { with: ROUTE }
  validates(*TIMES, *PARTS, numericality: { only_integer: true, in: 0..MAX_MS }, allow_nil: true)
  validates :cls, numericality: { in: 0..MAX_CLS }, allow_nil: true
  validates :navigation, inclusion: { in: NAVIGATIONS }, allow_nil: true
  validates(*TARGETS, length: { maximum: MAX_TARGET }, allow_nil: true)
  validate :measured_something

  scope :since, ->(time) { where(created_at: time..) }

  private

  def measured_something
    errors.add(:base, "nenhuma medida") if METRICS.all? { |metric| self[metric].nil? }
  end
end
