# frozen_string_literal: true

module Addressing
  class Locale
    def self.match(first_locale, second_locale)
      return false if first_locale.to_s.empty? || second_locale.to_s.empty?

      canonicalize(first_locale) == canonicalize(second_locale)
    end

    # Checks whether two locales have at least one common candidate.
    #
    # For example, "de" and "de-AT" will match because they both have
    # "de" in common.
    def self.match_candidates(first_locale, second_locale)
      return false if first_locale.to_s.empty? || second_locale.to_s.empty?

      (candidates(canonicalize(first_locale)) & candidates(canonicalize(second_locale))).any?
    end

    # Gets the first candidate of the locale, then of the fallback locale,
    # that is available.
    #
    # @raise [UnknownLocaleError] if none is available
    def self.resolve(available_locales, locale, fallback_locale = nil)
      locale = canonicalize(locale)
      resolved_locale = candidates(locale, fallback_locale).find { |candidate| available_locales.include?(candidate) }

      raise UnknownLocaleError.new(locale) if resolved_locale.nil?

      resolved_locale
    end

    # Standardizes separators and capitalization, turning
    # a locale such as "sr_rs_latn" into "sr-RS-Latn".
    def self.canonicalize(locale)
      return locale if locale.to_s.empty?

      locale_parts = locale.downcase.tr("_", "-").split("-")

      locale_parts.map.with_index do |part, index|
        # The language code should stay lowercase.
        next part if index == 0

        # A script code.
        next part.capitalize if part.length == 4

        # Country or variant code.
        part.upcase
      end.join("-")
    end

    # Gets locale candidates.
    #
    # For example, "bs-Cyrl-BA" has the following candidates:
    # 1) bs-Cyrl-BA
    # 2) bs-Cyrl
    # 3) bs
    #
    # The locale is de-aliased first: the candidates for "sh" start with
    # "sr-Latn".
    def self.candidates(locale, fallback_locale = nil)
      candidates = lineage(replace_alias(locale))
      candidates += lineage(fallback_locale) if fallback_locale
      candidates.uniq
    end

    # Gets the given locale followed by its parents.
    def self.lineage(locale)
      lineage = [locale]
      lineage << locale while (locale = parent(locale))
      lineage
    end
    private_class_method :lineage

    def self.parent(locale)
      parent = definitions["parents"].fetch(locale) { locale.include?("-") ? locale.rpartition("-").first : nil }

      # The library doesn't have data for the empty `und` locale, it
      # is more user friendly to use the configured fallback instead.
      (parent == "und") ? nil : parent
    end

    # Replaces a locale alias with the real locale.
    #
    # For example, "zh-CN" is replaced with "zh-Hans-CN".
    def self.replace_alias(locale)
      definitions["aliases"].fetch(locale, locale)
    end

    def self.definitions
      Addressing.data_source.fetch("locale")
    end
    private_class_method :definitions
  end
end
