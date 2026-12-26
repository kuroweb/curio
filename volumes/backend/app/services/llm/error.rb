module Llm
  class Error < StandardError
    # billed は、費用がかかったかもしれないか。
    def initialize(message, billed:)
      super(message)
      @billed = billed
    end

    def billed?
      @billed
    end
  end
end
