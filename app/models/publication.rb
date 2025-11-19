class Publication < ApplicationRecord
  belongs_to :user

  STATUSES = %w[draft published archived]

  validates :title, presence: true
  validates :content, presence: true
  validates :status, inclusion: { in: STATUSES }

  scope :active, -> { where(deleted_at: nil) }
end
