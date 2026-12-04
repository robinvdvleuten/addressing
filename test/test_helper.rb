# frozen_string_literal: true

require "bundler/setup"
require "active_record"
Bundler.require(:default)

require "minitest/autorun"
require "minitest/pride"

require_relative "support/assertions"
require_relative "support/data_source"

ActiveRecord::Base.logger = ActiveSupport::Logger.new(ENV["VERBOSE"] ? $stdout : nil)
ActiveRecord::Migration.verbose = ENV["VERBOSE"]

ActiveRecord::Base.establish_connection adapter: "sqlite3", database: ":memory:"

ActiveRecord::Migration.create_table :addresses do |t|
  Addressing::Address::FIELDS.each { |field| t.string field }
end

class Address < ActiveRecord::Base
  validates_address_format
end

# A host without change tracking.
class PlainAddress
  include ActiveModel::Model
  extend Addressing::Model

  attr_accessor(*Addressing::Address::FIELDS)

  validates_address_format
end
