# frozen_string_literal: true

# A row that can be spent once. The delete itself decides who spent it: of two
# requests that read the same row at the same time, one deletes it and the other
# deletes nothing. (destroy! does not raise when the row is already gone.)
module SingleUse
  extend ActiveSupport::Concern

  # Deletes the row. True only for the caller that deleted it.
  def spend = self.class.where(id: id).delete_all == 1
end
