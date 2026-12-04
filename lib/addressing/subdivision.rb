# frozen_string_literal: true

require "digest"

module Addressing
  # Represents administrative subdivisions within countries.
  #
  # Subdivisions can be hierarchical with up to three levels:
  # Administrative Area -> Locality -> Dependent Locality
  #
  # @example Get subdivisions for Brazil
  #   states = Addressing::Subdivision.all(['BR'])
  #   states.each do |code, state|
  #     puts "#{code}: #{state.name}"
  #     municipalities = state.children
  #   end
  #
  # @example Get subdivisions for a Brazilian state
  #   municipalities = Addressing::Subdivision.all(['BR', 'CE'])
  class Subdivision
    # The subdivision chain of an address.
    #
    # subdivisions holds the matched predefined subdivisions, ordered from the
    # administrative area downward. unmatched_level is the position, in the
    # values given to Subdivision.chain, of the value that matched no
    # predefined subdivision, or nil when there was none.
    Chain = Data.define(:subdivisions, :unmatched_level)

    class << self
      # Resolves the subdivision chain for the values of the subdivision levels.
      #
      # The walk goes down the levels and stops at the first empty value, at
      # the first value that matches no predefined subdivision, or at a
      # subdivision without children.
      #
      # @param country_code [String] Country code
      # @param values [Array<String, nil>] Values of the subdivision fields of the address format, in order
      # @return [Chain]
      #
      # @example
      #   chain = Addressing::Subdivision.chain("BR", ["CE", "Fortaleza"])
      #   chain.subdivisions.map(&:code) # => ["CE", "Fortaleza"]
      #   chain.unmatched_level          # => nil
      def chain(country_code, values)
        parents = [country_code]
        subdivisions = []

        return Chain.new(subdivisions: subdivisions, unmatched_level: nil) if load_definitions(parents).empty?

        values.each_with_index do |value, level|
          # This level is empty, so there can be no sublevels.
          break if Blank.blank?(value)

          subdivision = get(value, parents)
          return Chain.new(subdivisions: subdivisions, unmatched_level: level) if subdivision.nil?

          subdivisions << subdivision
          break unless subdivision.children?

          parents += [value]
        end

        Chain.new(subdivisions: subdivisions, unmatched_level: nil)
      end

      # Gets a Subdivision instance by ID and parent hierarchy.
      #
      # @param id [String] Subdivision ID
      # @param parents [Array<String>] Parent hierarchy (e.g., ['BR'] or ['BR', 'CE'])
      # @return [Subdivision, nil] Subdivision instance or nil if not found
      def get(id, parents)
        definitions = load_definitions(parents)
        return nil unless definitions.dig("subdivisions", id)

        create_subdivision_from_definitions(id, definitions, load_parent(definitions))
      end

      # Returns all subdivision instances for the provided parents.
      #
      # @param parents [Array<String>] Parent hierarchy (e.g., ['BR'] or ['BR', 'CE'])
      # @return [Hash<String, Subdivision>] Hash of subdivision ID => Subdivision instance
      def all(parents)
        definitions = load_definitions(parents)
        return {} if definitions.empty?

        parent = load_parent(definitions)
        definitions["subdivisions"].keys.to_h { |id| [id, create_subdivision_from_definitions(id, definitions, parent)] }
      end

      # Checks whether there are subdivisions for the provided parents, without building them.
      #
      # @api private
      # @param parents [Array<String>] Parent hierarchy (e.g., ['BR'] or ['BR', 'CE'])
      # @return [Boolean]
      def any?(parents)
        !load_definitions(parents).fetch("subdivisions", {}).empty?
      end

      # Returns a list of subdivisions for the provided parents.
      def list(parents, locale = nil)
        definitions = load_definitions(parents)
        return {} if definitions.empty?

        use_local_name = Locale.match_candidates(locale, definitions["locale"])

        definitions["subdivisions"].transform_values { |definition| use_local_name ? definition["local_name"] : definition["name"] }
      end

      # Gets the key of the subdivision group for the provided parents.
      #
      # The key names the data file of the subdivision group. The data sync
      # names the files with it, so this is the only home of the naming rule.
      #
      # @api private
      # @param parents [Array<String>] Parent hierarchy (e.g., ['BR'] or ['BR', 'CE'])
      # @return [String]
      def group_key(parents)
        raise ArgumentError, "The parents argument must not be empty." if parents.empty?

        # Country codes are matched case-insensitively, subdivision IDs are not.
        country_code = parents[0].upcase
        subdivision_ids = parents.drop(1)

        return country_code if subdivision_ids.empty?

        # The second parent is an ISO code, it can be used as-is.
        return "#{country_code}-#{subdivision_ids[0]}" if subdivision_ids.length == 1 && subdivision_ids[0].length <= 3

        # A dash per key allows the depth to be guessed later.
        # Hash the remaining keys to ensure that the group is ASCII safe.
        country_code + "-" * subdivision_ids.length + Digest::SHA1.hexdigest(subdivision_ids.join("-"))
      end

      # Gets the parents of a subdivision group from its definitions.
      #
      # @api private
      # @param definitions [Hash] Definitions of a subdivision group
      # @return [Array<String>]
      def parents_of(definitions)
        # The 'parents' key is omitted when it contains just the country code.
        definitions["parents"] || [definitions["country_code"]]
      end

      protected

      def load_definitions(parents)
        Addressing.data_source.fetch("subdivision/#{group_key(parents)}") { |definitions| process_definitions(definitions) } || {}
      end

      # Adds the keys and values that the JSON files leave out for brevity.
      def process_definitions(definitions)
        # Definitions of the wrong shape are treated as if they didn't exist.
        # The data verifier reports them, malformed JSON raises in the data source.
        return {} unless definitions.is_a?(Hash) && definitions["subdivisions"].is_a?(Hash)

        definitions["subdivisions"].each do |id, definition|
          # Upstream writes a definition without keys as an empty JSON array.
          definition = definitions["subdivisions"][id] = {} unless definition.is_a?(Hash)

          definition["country_code"] = definitions["country_code"]
          definition["id"] = id

          if definitions.key?("locale")
            definition["locale"] = definitions["locale"]
          end

          if !definition.key?("name")
            definition["name"] = id
          end

          # The local_name value is only specified if it doesn't match
          # the name one.
          if definitions.key?("locale") && !definition.key?("local_name")
            definition["local_name"] = definition["name"]
          end

          # The code and local_code values are only specified if they
          # don't match the name and local_name ones.
          if !definition.key?("code")
            definition["code"] = definition["name"]
          end

          if !definition.key?("local_code") && definition.key?("local_name")
            definition["local_code"] = definition["local_name"]
          end
        end

        definitions
      end

      def load_parent(definitions)
        parents = parents_of(definitions)
        get(parents[-1], parents[0...-1]) if parents.size > 1
      end

      def create_subdivision_from_definitions(id, definitions, parent)
        definition = definitions["subdivisions"][id]
        parents = parents_of(definitions)

        children = definition["has_children"] ? LazySubdivisions.new(parents + [id]) : {}

        new(
          id: id,
          parent: parent,
          country_code: definition["country_code"],
          locale: definition["locale"],
          code: definition["code"],
          local_code: definition["local_code"],
          name: definition["name"],
          local_name: definition["local_name"],
          postal_code_pattern: definition["postal_code_pattern"],
          children: children
        )
      end
    end

    attr_reader :id, :parent, :country_code, :locale, :code, :local_code, :name, :local_name, :postal_code_pattern, :children

    def initialize(definition = {})
      [:country_code, :id, :code, :name].each do |required_property|
        if definition[required_property].nil?
          raise ArgumentError, "Missing required property #{required_property}."
        end
      end

      definition = {
        parent: nil,
        locale: nil,
        local_code: nil,
        local_name: nil,
        postal_code_pattern: nil,
        children: {}
      }.merge(definition)

      @id = definition[:id]
      @parent = definition[:parent]
      @country_code = definition[:country_code]
      @locale = definition[:locale]
      @code = definition[:code]
      @local_code = definition[:local_code]
      @name = definition[:name]
      @local_name = definition[:local_name]
      @postal_code_pattern = definition[:postal_code_pattern]
      @children = definition[:children]
    end

    def children?
      @children.any?
    end

    def to_h
      {
        id: id,
        parent: parent,
        country_code: country_code,
        locale: locale,
        code: code,
        local_code: local_code,
        name: name,
        local_name: local_name,
        postal_code_pattern: postal_code_pattern,
        children: children
      }
    end
  end
end
