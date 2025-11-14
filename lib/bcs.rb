# frozen_string_literal: true

require_relative "bcs/version"
require_relative "bcs/reader"
require_relative "bcs/writer"
require_relative "bcs/type"
require_relative "bcs/uleb"
require "base64"

# BCS - Binary Canonical Serialization for Ruby
#
# This module provides functionality for serializing and deserializing data
# according to the Binary Canonical Serialization specification used in
# blockchain applications like Move language.
#
# @example Basic usage
#   # Define a struct
#   coin = Bcs.struct("Coin", {
#     id: Bcs.bytes(32),
#     value: Bcs.u64
#   })
#
#   # Serialize data
#   bytes = coin.serialize({
#     id: Array.new(32, 0),
#     value: 1000000
#   })
#
#   # Deserialize data
#   data = coin.deserialize(bytes)
module Bcs
  class Error < StandardError; end
  class SerializationError < Error; end
  class DeserializationError < Error; end
  class ValidationError < Error; end

  # Main BCS namespace for type definitions
  class << self
    # Create an 8-bit unsigned integer type
    # @return [Type] A u8 type
    def u8
      Type.new(
        name: "u8",
        size: 1,
        read: ->(reader) { reader.read_u8 },
        write: ->(value, writer) { writer.write_u8(value) },
        validate: ->(value) { validate_uint(value, 8) }
      )
    end

    # Create a 16-bit unsigned integer type
    # @return [Type] A u16 type
    def u16
      Type.new(
        name: "u16",
        size: 2,
        read: ->(reader) { reader.read_u16 },
        write: ->(value, writer) { writer.write_u16(value) },
        validate: ->(value) { validate_uint(value, 16) }
      )
    end

    # Create a 32-bit unsigned integer type
    # @return [Type] A u32 type
    def u32
      Type.new(
        name: "u32",
        size: 4,
        read: ->(reader) { reader.read_u32 },
        write: ->(value, writer) { writer.write_u32(value) },
        validate: ->(value) { validate_uint(value, 32) }
      )
    end

    # Create a 64-bit unsigned integer type
    # @return [Type] A u64 type
    def u64
      Type.new(
        name: "u64",
        size: 8,
        read: ->(reader) { reader.read_u64 },
        write: ->(value, writer) { writer.write_u64(value) },
        validate: ->(value) { validate_uint(value, 64) }
      )
    end

    # Create a 128-bit unsigned integer type
    # @return [Type] A u128 type
    def u128
      Type.new(
        name: "u128",
        size: 16,
        read: ->(reader) { reader.read_u128 },
        write: ->(value, writer) { writer.write_u128(value) },
        validate: ->(value) { validate_uint(value, 128) }
      )
    end

    # Create a 256-bit unsigned integer type
    # @return [Type] A u256 type
    def u256
      Type.new(
        name: "u256",
        size: 32,
        read: ->(reader) { reader.read_u256 },
        write: ->(value, writer) { writer.write_u256(value) },
        validate: ->(value) { validate_uint(value, 256) }
      )
    end

    # Create a boolean type
    # @return [Type] A boolean type
    def bool
      Type.new(
        name: "bool",
        size: 1,
        read: ->(reader) { reader.read_u8 == 1 },
        write: ->(value, writer) { writer.write_u8(value ? 1 : 0) },
        validate: ->(value) { validate_bool(value) }
      )
    end

    # Create a string type (UTF-8 encoded)
    # @return [Type] A string type
    def string
      Type.new(
        name: "string",
        read: ->(reader) {
          length = reader.read_uleb128
          reader.read_string(length)
        },
        write: ->(value, writer) {
          bytes = value.encode('UTF-8')
          writer.write_uleb128(bytes.length)
          writer.write_bytes(bytes)
        },
        validate: ->(value) { validate_string(value) }
      )
    end

    # Create a fixed-length byte array type
    # @param size [Integer] The size of the byte array
    # @return [Type] A bytes type
    def bytes(size)
      Type.new(
        name: "bytes[#{size}]",
        size: size,
        read: ->(reader) { reader.read_bytes(size) },
        write: ->(value, writer) {
          validated_bytes = validate_bytes(value, size)
          writer.write_bytes(validated_bytes)
        }
      )
    end

    # Create an unsigned LEB128 encoded integer type
    # @return [Type] A uleb128 type
    def uleb128
      Type.new(
        name: "uleb128",
        read: ->(reader) { reader.read_uleb128 },
        write: ->(value, writer) {
          validate_uint(value, 32) # Reasonable limit for ULEB128
          writer.write_uleb128(value)
        }
      )
    end

    # Create a vector type (dynamic array)
    # @param element_type [Type] The type of elements in the vector
    # @return [Type] A vector type
    def vector(element_type)
      Type.new(
        name: "vector<#{element_type.name}>",
        read: ->(reader) {
          length = reader.read_uleb128
          Array.new(length) { element_type.read(reader) }
        },
        write: ->(value, writer) {
          validate_array(value)
          writer.write_uleb128(value.length)
          value.each { |item| element_type.write(item, writer) }
        }
      )
    end

    # Create a fixed-length array type
    # @param size [Integer] The size of the array
    # @param element_type [Type] The type of elements in the array
    # @return [Type] A fixed array type
    def fixed_array(size, element_type)
      Type.new(
        name: "#{element_type.name}[#{size}]",
        size: size * element_type.size,
        read: ->(reader) {
          Array.new(size) { element_type.read(reader) }
        },
        write: ->(value, writer) {
          validate_fixed_array(value, size)
          value.each { |item| element_type.write(item, writer) }
        }
      )
    end

    # Create an optional type (Option)
    # @param inner_type [Type] The type of the optional value
    # @return [Type] An option type
    def option(inner_type)
      enum_type = enum("Option", {
        none: nil,
        some: inner_type
      })

      Type.new(
        name: "Option<#{inner_type.name}>",
        read: ->(reader) {
          value = enum_type.read(reader)
          value[:some] || nil
        },
        write: ->(value, writer) {
          if value.nil?
            enum_type.write({ none: true }, writer)
          else
            enum_type.write({ some: value }, writer)
          end
        }
      )
    end

    # Create a struct type
    # @param name [String] The name of the struct
    # @param fields [Hash] Hash of field names to types
    # @return [Type] A struct type
    def struct(name, fields)
      Type.new(
        name: name,
        read: ->(reader) {
          result = {}
          fields.each do |field_name, field_type|
            result[field_name.to_sym] = field_type.read(reader)
          end
          result
        },
        write: ->(value, writer) {
          fields.each do |field_name, field_type|
            field_value = value[field_name.to_sym] || value[field_name.to_s]
            field_type.write(field_value, writer)
          end
        },
        validate: ->(value) { validate_struct(value, fields.keys) }
      )
    end

    # Create an enum type
    # @param name [String] The name of the enum
    # @param variants [Hash] Hash of variant names to types (nil for unit variants)
    # @return [Type] An enum type
    def enum(name, variants)
      variant_array = variants.to_a
      Type.new(
        name: name,
        read: ->(reader) {
          index = reader.read_uleb128
          variant_name, variant_type = variant_array[index]
          if variant_type.nil?
            { variant_name.to_sym => true }
          else
            { variant_name.to_sym => variant_type.read(reader) }
          end
        },
        write: ->(value, writer) {
          variant_name, variant_value = value.first
          index = variant_array.find_index { |name, _| name.to_sym == variant_name }
          raise SerializationError, "Unknown enum variant: #{variant_name}" if index.nil?

          writer.write_uleb128(index)
          variant_type = variant_array[index][1]
          variant_type.write(variant_value, writer) unless variant_type.nil?
        },
        validate: ->(value) { validate_enum(value, variant_array) }
      )
    end

    # Create a tuple type
    # @param types [Array<Type>] Array of types for tuple elements
    # @return [Type] A tuple type
    def tuple(types)
      type_names = types.map(&:name).join(', ')
      Type.new(
        name: "(#{type_names})",
        read: ->(reader) {
          types.map { |type| type.read(reader) }
        },
        write: ->(value, writer) {
          validate_tuple(value, types.length)
          value.each_with_index do |item, index|
            types[index].write(item, writer)
          end
        }
      )
    end

    # Create a map type
    # @param key_type [Type] The type of keys
    # @param value_type [Type] The type of values
    # @return [Type] A map type
    def map(key_type, value_type)
      tuple_type = tuple([key_type, value_type])
      vector_type = vector(tuple_type)

      Type.new(
        name: "Map<#{key_type.name}, #{value_type.name}>",
        read: ->(reader) {
          pairs = vector_type.read(reader)
          pairs.to_h
        },
        write: ->(value, writer) {
          validate_map(value)
          pairs = value.map { |k, v| [k, v] }
          vector_type.write(pairs, writer)
        }
      )
    end

    private

    # Validation methods
    def validate_uint(value, bits)
      raise ValidationError, "Expected integer, got #{value.class}" unless value.is_a?(Integer)
      max_value = (1 << bits) - 1
      raise ValidationError, "Value #{value} too large for #{bits}-bit unsigned integer" if value < 0 || value > max_value
    end

    def validate_bool(value)
      unless [true, false].include?(value)
        raise ValidationError, "Expected boolean, got #{value.class}: #{value}"
      end
    end

    def validate_string(value)
      raise ValidationError, "Expected string, got #{value.class}" unless value.is_a?(String)
    end

    def validate_bytes(value, expected_size)
      bytes = case value
              when String then value.unpack('C*')
              when Array then value
              when Integer then Array(expected_size) { value }
              else raise ValidationError, "Invalid bytes type: #{value.class}"
              end
      raise ValidationError, "Expected #{expected_size} bytes, got #{bytes.length}" if bytes.length != expected_size
      bytes.pack('C*')
    end

    def validate_array(value)
      raise ValidationError, "Expected array, got #{value.class}" unless value.is_a?(Array)
    end

    def validate_fixed_array(value, expected_size)
      validate_array(value)
      raise ValidationError, "Expected array of size #{expected_size}, got #{value.length}" if value.length != expected_size
    end

    def validate_struct(value, expected_fields)
      raise ValidationError, "Expected hash-like object, got #{value.class}" unless value.respond_to?(:[])
      expected_fields.each do |field|
        unless value.respond_to?(:[]) && (value[field.to_sym] || value[field.to_s])
          raise ValidationError, "Missing struct field: #{field}"
        end
      end
    end

    def validate_enum(value, variants)
      raise ValidationError, "Expected hash with single variant, got #{value.class}" unless value.is_a?(Hash) && value.length == 1
      variant_name = value.keys.first
      variant_types = variants.map(&:first)
      unless variant_types.include?(variant_name.to_s)
        raise ValidationError, "Unknown enum variant: #{variant_name}"
      end
    end

    def validate_tuple(value, expected_size)
      raise ValidationError, "Expected array, got #{value.class}" unless value.is_a?(Array)
      raise ValidationError, "Expected tuple of size #{expected_size}, got #{value.length}" if value.length != expected_size
    end

    def validate_map(value)
      raise ValidationError, "Expected hash, got #{value.class}" unless value.is_a?(Hash)
    end
  end
end