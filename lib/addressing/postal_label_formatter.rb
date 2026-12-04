# frozen_string_literal: true

require "addressing/default_formatter"

module Addressing
  class PostalLabelFormatter < DefaultFormatter
    DEFAULT_OPTIONS = DefaultFormatter::DEFAULT_OPTIONS.merge(html: false, origin_country: "")

    protected

    # The origin country has no default, so format raises until it is given,
    # to the constructor or to format.
    def assert_options(options)
      super

      return unless options.key?(:origin_country)

      origin_country = options[:origin_country]
      raise ArgumentError, "The option `origin_country` must be a non-empty string." unless origin_country.is_a?(String) && !origin_country.empty?
    end

    def build_view(address, address_format, options)
      view = super
      view.each do |key, element|
        element[:value] = element[:value].upcase if address_format.uppercase_fields.include?(key)
      end

      if address.country_code != options[:origin_country].upcase
        postal_code = view[AddressField::POSTAL_CODE]
        postal_code[:value] = "#{address_format.postal_code_prefix}#{postal_code[:value]}" if postal_code && !postal_code[:value].empty?

        # Universal Postal Union says: "The name of the country of
        # destination shall be written preferably in the language of the
        # country of origin. To avoid any difficulty in the countries of
        # transit, it is desirable for the name of the country of
        # destination to be added in an internationally known language.
        country = view["country"][:value]
        english_country = country_name(address.country_code, "en")

        if country != english_country
          country += " - #{english_country}"
        end

        view["country"][:value] = country.upcase
      else
        # The country is not written in case of domestic mailing.
        view["country"][:value] = ""
      end

      view
    end
  end
end
