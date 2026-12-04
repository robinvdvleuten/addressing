# frozen_string_literal: true

require "addressing/enum"

module Addressing
  class LocalityType < Enum
    CITY = "city"
    DISTRICT = "district"
    POST_TOWN = "post_town"
    SUBURB = "suburb"
    TOWN_CITY = "town_city"

    def self.default
      CITY
    end
  end
end
