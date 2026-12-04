# frozen_string_literal: true

require_relative "test_helper"

class AddressTest < Minitest::Test
  def test_constructor
    address = Addressing::Address.new(country_code: "US", administrative_area: "CA", locality: "Mountain View", dependent_locality: "MV", postal_code: "94043", sorting_code: "94044", address_line1: "1600 Amphitheatre Parkway", address_line2: "Google Bldg 41", address_line3: "Office 35", organization: "Google Inc.", given_name: "John", additional_name: "L.", family_name: "Smith", locale: "en")

    assert_equal "US", address.country_code
    assert_equal "CA", address.administrative_area
    assert_equal "Mountain View", address.locality
    assert_equal "MV", address.dependent_locality
    assert_equal "94043", address.postal_code
    assert_equal "94044", address.sorting_code
    assert_equal "1600 Amphitheatre Parkway", address.address_line1
    assert_equal "Google Bldg 41", address.address_line2
    assert_equal "Office 35", address.address_line3
    assert_equal "Google Inc.", address.organization
    assert_equal "John", address.given_name
    assert_equal "L.", address.additional_name
    assert_equal "Smith", address.family_name
    assert_equal "en", address.locale
  end

  def test_with_methods_return_a_changed_copy
    original = Addressing::Address.new
    values = {
      country_code: "US", administrative_area: "CA", locality: "Mountain View", dependent_locality: "MV",
      postal_code: "94043", sorting_code: "94044", address_line1: "1600 Amphitheatre Parkway",
      address_line2: "Google Bldg 41", address_line3: "Office 35", organization: "Google Inc.",
      given_name: "John", additional_name: "L.", family_name: "Smith", locale: "en"
    }

    values.each do |field, value|
      address = original.public_send(:"with_#{field}", value)

      assert_equal value, address.public_send(field), field
      assert_equal Addressing::Address.new, original, field
    end
  end

  def test_country_code_is_upcased
    assert_equal "US", Addressing::Address.new(country_code: "us").country_code
    assert_equal "US", Addressing::Address.new.with_country_code("us").country_code
    assert_equal Addressing::Address.new(country_code: "US"), Addressing::Address.new(country_code: "us")
    assert_equal "", Addressing::Address.new(country_code: "").country_code
  end
end
