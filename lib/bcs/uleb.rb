# frozen_string_literal: true

module Bcs
  # ULEB128 (Unsigned Little Endian Base 128) encoding/decoding
  module Uleb
    # Encode an unsigned integer as ULEB128
    # @param value [Integer] The value to encode
    # @param writer [Writer] The writer to write to
    def self.encode(value, writer)
      loop do
        byte = value & 0x7F
        value >>= 7
        if value != 0
          byte |= 0x80
        end
        writer.write_u8(byte)
        break if value == 0
      end
    end

    # Decode ULEB128 from a reader
    # @param reader [Reader] The reader to read from
    # @return [Integer] The decoded value
    def self.decode(reader)
      result = 0
      shift = 0

      loop do
        byte = reader.read_u8
        result |= (byte & 0x7F) << shift

        if (byte & 0x80) == 0
          return result
        end

        shift += 7
        if shift >= 64
          raise DeserializationError, "ULEB128 value too large"
        end
      end
    end

    # Encode a value to ULEB128 bytes
    # @param value [Integer] The value to encode
    # @return [String] The encoded bytes
    def self.encode_bytes(value)
      writer = Writer.new
      encode(value, writer)
      writer.to_bytes
    end

    # Decode ULEB128 from bytes
    # @param bytes [String] The bytes to decode
    # @return [Integer] The decoded value
    def self.decode_bytes(bytes)
      reader = Reader.new(bytes)
      decode(reader)
    end
  end
end