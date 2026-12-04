# frozen_string_literal: true

module Addressing
  class Error < StandardError; end

  class UnknownCountryError < Error
    def initialize(country_code)
      super("Unknown country code: #{country_code}")
      @country_code = country_code
    end

    attr_reader :country_code
  end

  class UnknownLocaleError < Error
    def initialize(locale)
      super("Unknown locale: #{locale}")
      @locale = locale
    end

    attr_reader :locale
  end

  class InvalidArgumentError < Error; end
end
