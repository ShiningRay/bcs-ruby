# frozen_string_literal: true

require_relative "uleb"

module Bcs
  # BCS Reader for deserializing binary data
  class Reader
    attr_reader :position

    def initialize(data)
      @data = if data.is_a?(String)
                data
              else
                data.pack('C*')
              end
      @position = 0
    end

    # Check if we've reached the end of the data
    # @return [Boolean] True if at end
    def eof?
      @position >= @data.length
    end

    # Read a single byte (8-bit unsigned integer)
    # @return [Integer] The byte value
    def read_u8
      ensure_bytes_available(1)
      value = @data.getbyte(@position)
      @position += 1
      value
    end

    # Read 16-bit unsigned integer (little-endian)
    # @return [Integer] The value
    def read_u16
      ensure_bytes_available(2)
      value = @data[@position, 2].unpack('v')[0]
      @position += 2
      value
    end

    # Read 32-bit unsigned integer (little-endian)
    # @return [Integer] The value
    def read_u32
      ensure_bytes_available(4)
      value = @data[@position, 4].unpack('V')[0]
      @position += 4
      value
    end

    # Read 64-bit unsigned integer (little-endian)
    # @return [Integer] The value
    def read_u64
      ensure_bytes_available(8)
      # Ruby's unpack doesn't directly support 64-bit, so we combine two 32-bit values
      low = @data[@position, 4].unpack('V')[0]
      high = @data[@position + 4, 4].unpack('V')[0]
      @position += 8
      (high << 32) | low
    end

    # Read 128-bit unsigned integer (little-endian)
    # @return [Integer] The value
    def read_u128
      ensure_bytes_available(16)
      # Read as four 32-bit chunks and combine
      chunk0 = @data[@position, 4].unpack('V')[0]
      chunk1 = @data[@position + 4, 4].unpack('V')[0]
      chunk2 = @data[@position + 8, 4].unpack('V')[0]
      chunk3 = @data[@position + 12, 4].unpack('V')[0]
      @position += 16
      ((chunk3 << 96) | (chunk2 << 64) | (chunk1 << 32) | chunk0)
    end

    # Read 256-bit unsigned integer (little-endian)
    # @return [Integer] The value
    def read_u256
      ensure_bytes_available(32)
      # Read as eight 32-bit chunks and combine
      value = 0
      8.times do |i|
        chunk = @data[@position + i * 4, 4].unpack('V')[0]
        value |= (chunk << (i * 32))
      end
      @position += 32
      value
    end

    # Read unsigned LEB128 encoded integer
    # @return [Integer] The decoded value
    def read_uleb128
      Uleb.decode(self)
    end

    # Read specified number of bytes
    # @param length [Integer] Number of bytes to read
    # @return [String] The bytes as a string
    def read_bytes(length)
      ensure_bytes_available(length)
      bytes = @data[@position, length]
      @position += length
      bytes
    end

    # Read a UTF-8 string of specified length
    # @param length [Integer] Number of bytes to read
    # @return [String] The decoded string
    def read_string(length)
      bytes = read_bytes(length)
      bytes.force_encoding('UTF-8')
      bytes
    end

    # Peek at the next byte without advancing position
    # @return [Integer] The next byte value
    def peek_u8
      ensure_bytes_available(1)
      @data.getbyte(@position)
    end

    # Skip specified number of bytes
    # @param length [Integer] Number of bytes to skip
    def skip(length)
      ensure_bytes_available(length)
      @position += length
    end

    # Get remaining bytes
    # @return [String] Remaining bytes
    def remaining_bytes
      @data[@position..-1]
    end

    # Get remaining byte count
    # @return [Integer] Number of remaining bytes
    def remaining_count
      @data.length - @position
    end

    private

    # Ensure there are enough bytes available to read
    # @param required [Integer] Number of bytes required
    # @raise [DeserializationError] If not enough bytes available
    def ensure_bytes_available(required)
      if @position + required > @data.length
        raise DeserializationError, "Not enough bytes available: required #{required}, available #{remaining_count}"
      end
    end
  end
end