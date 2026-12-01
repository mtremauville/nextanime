class StreamingLink < ApplicationRecord
  belongs_to :title
  belongs_to :streaming_platform

  validates :url, presence: true, uniqueness: { scope: :title_id }
end
