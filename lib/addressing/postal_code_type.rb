# frozen_string_literal: true

require "addressing/enum"

module Addressing
  class PostalCodeType < Enum
    EIR = "eircode"
    PIN = "pin"
    POSTAL = "postal"
    ZIP = "zip"

    def self.default
      POSTAL
    end
  end
end
