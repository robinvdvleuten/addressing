# frozen_string_literal: true

require "addressing/address"
require "addressing/address_field"
require "addressing/address_format"
require "addressing/address_validator"
require "addressing/administrative_area_type"
require "addressing/blank"
require "addressing/country"
require "addressing/data_source"
require "addressing/default_formatter"
require "addressing/dependent_locality_type"
require "addressing/enum"
require "addressing/exceptions"
require "addressing/field_override"
require "addressing/field_violation"
require "addressing/lazy_subdivisions"
require "addressing/locale"
require "addressing/locality_type"
require "addressing/model"
require "addressing/postal_code_type"
require "addressing/postal_label_formatter"
require "addressing/subdivision"
require "addressing/version"

if defined?(ActiveSupport.on_load)
  ActiveSupport.on_load(:active_record) do
    extend Addressing::Model
  end
end
