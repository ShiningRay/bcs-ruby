# frozen_string_literal: true

module Bcs
  # Represents a BCS type that can serialize and deserialize data
  class Type
    attr_reader :name, :size

    def initialize(name:, size: nil, read:, write:, validate: nil)
      @name = name
      @size = size
      @read_proc = read
      @write_proc = write
      @validate_proc = validate || proc { |value| value }
    end

    # Read a value from the reader
    # @param reader [Reader] The BCS reader
    # @return [Object] The deserialized value
    def read(reader)
      @read_proc.call(reader)
    end

    # Write a value to the writer
    # @param value [Object] The value to serialize
    # @param writer [Writer] The BCS writer
    def write(value, writer)
      @validate_proc.call(value)
      @write_proc.call(value, writer)
    end

    # Serialize a value to bytes
    # @param value [Object] The value to serialize
    # @return [String] The serialized bytes
    def serialize(value)
      writer = Writer.new
      write(value, writer)
      writer.to_bytes
    end

    # Deserialize bytes to a value
    # @param bytes [String] The bytes to deserialize
    # @return [Object] The deserialized value
    def deserialize(bytes)
      reader = Reader.new(bytes)
      read(reader)
    end

    # Deserialize from hex string
    # @param hex [String] Hex encoded string
    # @return [Object] The deserialized value
    def from_hex(hex)
      bytes = [hex].pack('H*')
      deserialize(bytes)
    end

    # Deserialize from base64 string
    # @param base64 [String] Base64 encoded string
    # @return [Object] The deserialized value
    def from_base64(base64)
      bytes = Base64.strict_decode64(base64)
      deserialize(bytes)
    end

    # Serialize to hex string
    # @param value [Object] The value to serialize
    # @return [String] Hex encoded string
    def to_hex(value)
      serialize(value).unpack('H*').first
    end

    # Serialize to base64 string
    # @param value [Object] The value to serialize
    # @return [String] Base64 encoded string
    def to_base64(value)
      Base64.strict_encode64(serialize(value))
    end

    # Transform this type with input/output conversion functions
    # @param input_proc [Proc] Function to transform input before serialization
    # @param output_proc [Proc] Function to transform output after deserialization
    # @param new_name [String] Optional new name for the transformed type
    # @return [Type] A new transformed type
    def transform(input_proc: nil, output_proc: nil, new_name: nil)
      Type.new(
        name: new_name || @name,
        size: @size,
        read: ->(reader) {
          value = @read_proc.call(reader)
          output_proc ? output_proc.call(value) : value
        },
        write: ->(value, writer) {
          transformed_value = input_proc ? input_proc.call(value) : value
          @write_proc.call(transformed_value, writer)
        },
        validate: @validate_proc
      )
    end
  end
end