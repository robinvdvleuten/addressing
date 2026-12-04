# frozen_string_literal: true

module Addressing
  module Model
    # The error message for each kind of field violation.
    FIELD_VIOLATION_MESSAGES = {
      blank: "should not be blank",
      present: "should be blank",
      invalid: "should be valid"
    }.freeze
    private_constant :FIELD_VIOLATION_MESSAGES

    def validates_address_format(
      fields: Address::FIELDS, field_overrides: nil, verify_postal_code: true, **options
    )
      fields = Array(fields)
      # The validator has the default field overrides.
      validator_options = {field_overrides: field_overrides}.compact.merge(verify_postal_code: verify_postal_code)

      # Without change tracking, as on a plain ActiveModel class, validate every time.
      options[:if] ||= -> { !respond_to?(:changes) || fields.any? { |f| changes.key?(f.to_s) } } unless options[:unless]

      validate :validate_address_format, **options

      # A method rather than a block, so that a later call, in a subclass for
      # example, replaces the configuration of an earlier one.
      define_method :validate_address_format do
        values = fields.each_with_object({}) { |f, v| v[f] = send(f) if respond_to?(f) }
        address = Address.new(**values)

        AddressValidator.validate(address, **validator_options).each do |violation|
          errors.add(violation.field, violation.kind, message: FIELD_VIOLATION_MESSAGES.fetch(violation.kind))
        end
      end
      private :validate_address_format
    end
  end
end
