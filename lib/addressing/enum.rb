# frozen_string_literal: true

module Addressing
  class Enum
    class << self
      def all
        @all ||= constants.to_h { |constant| [constant, const_get(constant)] }
      end

      def key(value)
        all.key(value)
      end

      def exists?(value)
        all.has_value?(value)
      end

      def assert_exists(value)
        raise ArgumentError, "#{value} is not a valid #{name} value." unless exists?(value)
      end

      def assert_all_exist(values)
        values.each { |value| assert_exists(value.to_s) }
      end
    end
  end

  private_constant :Enum
end
