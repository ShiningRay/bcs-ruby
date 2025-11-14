# frozen_string_literal: true

require "base64"
require_relative "uleb"

module Bcs
  # BCS Writer for serializing binary data
  class Writer
    attr_reader :position

    def initialize(initial_size: 1024)
      @buffer = String.new(capacity: initial_size)
      @position = 0
    end

    # Write a single byte (8-bit unsigned integer)
    # @param value [Integer] The byte value (0-255)
    # @return [self] Self for chaining
    def write_u8(value)
      validate_uint_range(value, 8)
      @buffer << [value].pack('C')
      @position += 1
      self
    end

    # Write 16-bit unsigned integer (little-endian)
    # @param value [Integer] The value (0-65535)
    # @return [self] Self for chaining
    def write_u16(value)
      validate_uint_range(value, 16)
      @buffer << [value].pack('v')
      @position += 2
      self
    end

    # Write 32-bit unsigned integer (little-endian)
    # @param value [Integer] The value (0-2^32-1)
    # @return [self] Self for chaining
    def write_u32(value)
      validate_uint_range(value, 32)
      @buffer << [value].pack('V')
      @position += 4
      self
    end

    # Write 64-bit unsigned integer (little-endian)
    # @param value [Integer] The value (0-2^64-1)
    # @return [self] Self for chaining
    def write_u64(value)
      validate_uint_range(value, 64)
      low = value & 0xFFFFFFFF
      high = (value >> 32) & 0xFFFFFFFF
      @buffer << [low, high].pack('VV')
      @position += 8
      self
    end

    # Write 128-bit unsigned integer (little-endian)
    # @param value [Integer] The value (0-2^128-1)
    # @return [self] Self for chaining
    def write_u128(value)
      validate_uint_range(value, 128)
      # Split into four 32-bit chunks
      chunks = []
      4.times do |i|
        chunks << ((value >> (i * 32)) & 0xFFFFFFFF)
      end
      @buffer << chunks.pack('VVVV')
      @position += 16
      self
    end

    # Write 256-bit unsigned integer (little-endian)
    # @param value [Integer] The value (0-2^256-1)
    # @return [self] Self for chaining
    def write_u256(value)
      validate_uint_range(value, 256)
      # Split into eight 32-bit chunks
      chunks = []
      8.times do |i|
        chunks << ((value >> (i * 32)) & 0xFFFFFFFF)
      end
      @buffer << chunks.pack('VVVVVVVV')
      @position += 32
      self
    end

    # Write unsigned LEB128 encoded integer
    # @param value [Integer] The value to encode
    # @return [self] Self for chaining
    def write_uleb128(value)
      Uleb.encode(value, self)
      self
    end

    # Write bytes
    # @param bytes [String, Array<Integer>] The bytes to write
    # @return [self] Self for chaining
    def write_bytes(bytes)
      str_bytes = if bytes.is_a?(Array)
                    bytes.pack('C*')
                  else
                    bytes.to_s
                  end
      @buffer << str_bytes
      @position += str_bytes.length
      self
    end

    # Write a UTF-8 string
    # @param string [String] The string to write
    # @return [self] Self for chaining
    def write_string(string)
      bytes = string.encode('UTF-8')
      write_bytes(bytes)
    end

    # Get the written bytes
    # @return [String] The serialized bytes
    def to_bytes
      @buffer.dup
    end

    # Get bytes as hex string
    # @return [String] Hex encoded string
    def to_hex
      @buffer.unpack('H*').first
    end

    # Get bytes as base64 string
    # @return [String] Base64 encoded string
    def to_base64
      Base64.strict_encode64(@buffer)
    end

    # Get the current buffer size
    # @return [Integer] Buffer size in bytes
    def size
      @buffer.length
    end

    # Clear the buffer
    # @return [self] Self for chaining
    def clear
      @buffer.clear
      @position = 0
      self
    end

    private

    # Validate integer is within the specified bit range
    # @param value [Integer] The value to validate
    # @param bits [Integer] Number of bits
    # @raise [SerializationError] If value is out of range
    def validate_uint_range(value, bits)
      unless value.is_a?(Integer)
        raise SerializationError, "Expected integer, got #{value.class}"
      end

      max_value = (1 << bits) - 1
      unless value >= 0 && value <= max_value
        raise SerializationError, "Value #{value} out of range for #{bits}-bit unsigned integer (0-#{max_value})"
      end
    end
  end
end