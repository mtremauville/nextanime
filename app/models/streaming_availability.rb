class StreamingAvailability < ApplicationRecord
  COUNTRY_CODE_FORMAT = /\A[A-Z]{2}\z/
  STREAMING_OFFER_TYPES = %w[flatrate free ads].freeze

  belongs_to :title
  belongs_to :streaming_platform

  # From the best offer to the worst: the offers are shown and ranked in this order.
  enum :offer_type, {
    flatrate: "flatrate",
    free: "free",
    ads: "ads",
    rent: "rent",
    buy: "buy"
  }, prefix: :offer, validate: true

  # What is watched through the platform itself: a rental or a purchase is paid for each title.
  scope :for_streaming, -> { where(offer_type: STREAMING_OFFER_TYPES) }

  validates :country_code, presence: true, format: { with: COUNTRY_CODE_FORMAT }
  validates :offer_type, uniqueness: { scope: %i[title_id streaming_platform_id country_code] }
end
