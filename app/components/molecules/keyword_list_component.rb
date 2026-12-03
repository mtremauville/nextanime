module Molecules
  # The keywords of a title as pills that wrap on as many lines as needed.
  class KeywordListComponent < ViewComponent::Base
    def initialize(keywords:)
      @keywords = keywords
      super()
    end

    private

    attr_reader :keywords
  end
end
