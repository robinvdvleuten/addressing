# frozen_string_literal: true

require "addressing/enum"

module Addressing
  class DependentLocalityType < Enum
    DISTRICT = "district"
    NEIGHBORHOOD = "neighborhood"
    VILLAGE_TOWNSHIP = "village_township"
    SUBURB = "suburb"
    TOWNLAND = "townland"

    def self.default
      SUBURB
    end
  end
end
