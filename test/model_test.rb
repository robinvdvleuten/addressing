# frozen_string_literal: true

require_relative "test_helper"
require "open3"

class ModelTest < Minitest::Test
  include FixtureData

  def test_blank
    address = Address.new
    assert address.valid?
  end

  def test_valid
    assert Address.new(**taiwan_values).valid?
  end

  def test_errors
    address = Address.new(taiwan_values.merge(address_line1: "", locality: "", postal_code: "40"))

    assert !address.valid?
    assert_equal [:address_line1, :locality, :postal_code], address.errors.attribute_names
    assert_equal ["should not be blank"], address.errors[:locality]
    assert_equal [{error: :blank}], address.errors.details[:locality]
    assert_equal ["should be valid"], address.errors[:postal_code]
    assert_equal [{error: :invalid}], address.errors.details[:postal_code]
  end

  def test_unknown_subdivision
    address = Address.new(taiwan_values.merge(dependent_locality: "INVALID"))

    assert !address.valid?
    assert_equal [{error: :invalid}], address.errors.details[:dependent_locality]
  end

  def test_unused_field
    address = Address.new(taiwan_values.merge(sorting_code: "CEDEX 1"))

    assert !address.valid?
    assert_equal ["should be blank"], address.errors[:sorting_code]
    assert_equal [{error: :present}], address.errors.details[:sorting_code]
  end

  def test_overridden_required_fields
    address_klass = Class.new(Address) do
      validates_address_format field_overrides: Addressing::FieldOverrides.new({"given_name" => Addressing::FieldOverride::OPTIONAL, "family_name" => Addressing::FieldOverride::OPTIONAL})
    end

    address = address_klass.new(
      country_code: "CN",
      administrative_area: "BJ",
      locality: "Xicheng Qu",
      postal_code: "123456",
      address_line1: "Yitiao Lu"
    )
    assert address.valid?
  end

  def test_required_address_line3_field
    address_klass = Class.new(Address) do
      validates_address_format field_overrides: Addressing::FieldOverrides.new({"address_line3" => Addressing::FieldOverride::REQUIRED})
    end

    address = address_klass.new(
      country_code: "CN",
      administrative_area: "BJ",
      locality: "Xicheng Qu",
      postal_code: "123456",
      address_line1: "Yitiao Lu",
      address_line3: "Building 5",
      given_name: "John",
      family_name: "Smith"
    )
    assert address.valid?

    address.address_line3 = ""
    assert !address.valid?
    assert address.errors.key?(:address_line3)
  end

  def test_hidden_postal_code_field
    address_klass = Class.new(Address) do
      validates_address_format field_overrides: Addressing::FieldOverrides.new({"postal_code" => Addressing::FieldOverride::HIDDEN})
    end

    address = address_klass.new(
      country_code: "CN",
      administrative_area: "BJ",
      locality: "Xicheng Qu",
      address_line1: "Yitiao Lu",
      postal_code: "INVALID",
      given_name: "John",
      family_name: "Smith"
    )
    assert !address.valid?
    assert address.errors.key?(:postal_code)
  end

  def test_hidden_subdivision_field
    address_klass = Class.new(Address) do
      validates_address_format field_overrides: Addressing::FieldOverrides.new({"administrative_area" => Addressing::FieldOverride::HIDDEN})
    end

    address = address_klass.new(
      country_code: "CN",
      administrative_area: "INVALID",
      locality: "Xicheng Qu",
      address_line1: "Yitiao Lu",
      postal_code: "123456",
      given_name: "John",
      family_name: "Smith"
    )
    assert !address.valid?
    assert address.errors.key?(:administrative_area)
  end

  def test_no_postal_code_validation
    address_klass = Class.new(Address) do
      validates_address_format verify_postal_code: false
    end

    address = address_klass.new(
      country_code: "CN",
      administrative_area: "BJ",
      locality: "Xicheng Qu",
      address_line1: "Yitiao Lu",
      postal_code: "INVALID",
      given_name: "John",
      family_name: "Smith"
    )
    assert address.valid?
  end

  def test_skips_validation_when_no_address_field_changed
    address = Address.new(country_code: "CN")
    address.save!(validate: false)

    assert address.reload.valid?

    address.address_line1 = "1098 Alta Ave"
    assert !address.valid?
    assert address.errors.key?(:locality)
  end

  def test_condition_replaces_change_detection
    address = Address.new(country_code: "CN")
    address.save!(validate: false)

    validated_klass = Class.new(Address) { validates_address_format if: -> { true } }
    assert !validated_klass.find(address.id).valid?

    skipped_klass = Class.new(Address) { validates_address_format unless: -> { true } }
    address = skipped_klass.find(address.id)
    address.address_line1 = "1098 Alta Ave"
    assert address.valid?
  end

  def test_missing_country_code
    address = Address.new(address_line1: "1098 Alta Ave")

    assert !address.valid?
    assert_equal ["should not be blank"], address.errors[:country_code]
    assert_equal [{error: :blank}], address.errors.details[:country_code]
    assert_equal [:country_code], address.errors.attribute_names
  end

  def test_plain_active_model_host
    address = PlainAddress.new(country_code: "CN", address_line1: "1098 Alta Ave")

    assert !address.valid?
    assert_equal [{error: :blank}], address.errors.details[:locality]
  end

  def test_plain_active_model_host_with_condition
    skipped_klass = Class.new(PlainAddress) { validates_address_format unless: -> { true } }
    assert skipped_klass.new(country_code: "CN").valid?

    validated_klass = Class.new(PlainAddress) { validates_address_format if: -> { true } }
    assert !validated_klass.new(country_code: "CN").valid?
  end

  def test_loads_without_active_model
    script = "require 'addressing'; puts Addressing.const_defined?(:Model), Object.const_defined?(:ActiveModel)"
    output, status = Open3.capture2e(RbConfig.ruby, "-I", File.expand_path("../lib", __dir__), "-e", script)
    assert status.success?, output

    model_defined, active_model_defined = output.lines(chomp: true)
    assert_equal "true", model_defined
    assert_equal "false", active_model_defined
  end

  private

  def taiwan_values
    {
      country_code: "CN",
      administrative_area: "TW",
      locality: "Taichung City",
      dependent_locality: "Xitun District",
      postal_code: "407",
      address_line1: "12345 Yitiao Lu",
      given_name: "John",
      family_name: "Smith"
    }
  end
end
