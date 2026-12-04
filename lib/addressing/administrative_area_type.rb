# frozen_string_literal: true

require "addressing/enum"

module Addressing
  class AdministrativeAreaType < Enum
    AREA = "area"
    CANTON = "canton"
    COUNTY = "county"
    DEPARTMENT = "department"
    DISTRICT = "district"
    DO_SI = "do_si"
    EMIRATE = "emirate"
    ISLAND = "island"
    PARISH = "parish"
    PREFECTURE = "prefecture"
    PROVINCE = "province"
    REGION = "region"
    STATE = "state"

    def self.default
      PROVINCE
    end
  end
end
