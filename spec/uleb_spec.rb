# frozen_string_literal: true

require "spec_helper"

RSpec.describe Bcs::Uleb do
  describe ".encode" do
    it "encodes single-byte values" do
      writer = Bcs::Writer.new
      described_class.encode(0, writer)
      expect(writer.to_bytes).to eq("\x00")

      writer.clear
      described_class.encode(1, writer)
      expect(writer.to_bytes).to eq("\x01")

      writer.clear
      described_class.encode(127, writer)
      expect(writer.to_bytes).to eq("\x7F")
    end

    it "encodes multi-byte values" do
      writer = Bcs::Writer.new
      described_class.encode(128, writer)
      expect(writer.to_bytes).to eq("\x80\x01")

      writer.clear
      described_class.encode(255, writer)
      expect(writer.to_bytes).to eq("\xFF\x01")

      writer.clear
      described_class.encode(16383, writer)
      expect(writer.to_bytes).to eq("\xFF\x7F")

      writer.clear
      described_class.encode(16384, writer)
      expect(writer.to_bytes).to eq("\x80\x80\x01")
    end

    it "encodes large values" do
      writer = Bcs::Writer.new
      described_class.encode(1000000, writer)
      # 1000000 in binary: 11110100001001000000
      # ULEB128: 11000000 10010000 00111101
      expect(writer.to_bytes).to eq("\xC0\x90\x3D")
    end
  end

  describe ".decode" do
    it "decodes single-byte values" do
      reader = Bcs::Reader.new("\x00")
      expect(described_class.decode(reader)).to eq(0)

      reader = Bcs::Reader.new("\x01")
      expect(described_class.decode(reader)).to eq(1)

      reader = Bcs::Reader.new("\x7F")
      expect(described_class.decode(reader)).to eq(127)
    end

    it "decodes multi-byte values" do
      reader = Bcs::Reader.new("\x80\x01")
      expect(described_class.decode(reader)).to eq(128)

      reader = Bcs::Reader.new("\xFF\x01")
      expect(described_class.decode(reader)).to eq(255)

      reader = Bcs::Reader.new("\xFF\x7F")
      expect(described_class.decode(reader)).to eq(16383)

      reader = Bcs::Reader.new("\x80\x80\x01")
      expect(described_class.decode(reader)).to eq(16384)
    end

    it "decodes large values" do
      reader = Bcs::Reader.new("\xC0\x90\x3D")
      expect(described_class.decode(reader)).to eq(1000000)
    end
  end

  describe ".encode_bytes" do
    it "encodes directly to bytes" do
      expect(described_class.encode_bytes(0)).to eq("\x00")
      expect(described_class.encode_bytes(127)).to eq("\x7F")
      expect(described_class.encode_bytes(128)).to eq("\x80\x01")
      expect(described_class.encode_bytes(16384)).to eq("\x80\x80\x01")
    end
  end

  describe ".decode_bytes" do
    it "decodes directly from bytes" do
      expect(described_class.decode_bytes("\x00")).to eq(0)
      expect(described_class.decode_bytes("\x7F")).to eq(127)
      expect(described_class.decode_bytes("\x80\x01")).to eq(128)
      expect(described_class.decode_bytes("\x80\x80\x01")).to eq(16384)
    end
  end

  describe "round-trip encoding" do
    it "round-trips various values correctly" do
      test_values = [
        0, 1, 42, 127, 128, 255, 256, 511, 512,
        1000, 4095, 4096, 8191, 8192, 16383, 16384,
        32767, 32768, 65535, 65536, 100000, 1000000,
        16777215, 16777216, 100000000, 1000000000
      ]

      test_values.each do |value|
        encoded = described_class.encode_bytes(value)
        decoded = described_class.decode_bytes(encoded)
        expect(decoded).to eq(value), "Round-trip failed for value #{value}"
      end
    end
  end

  describe "error handling" do
    it "raises error for incomplete data" do
      reader = Bcs::Reader.new("\x80")  # Incomplete multi-byte encoding
      expect { described_class.decode(reader) }.to raise_error(Bcs::DeserializationError)
    end

    it "raises error for values that would be too large" do
      # Create an encoding that would require more than 63 bits
      # This is a pathological case that shouldn't occur in normal usage
      large_encoding = "\x80" * 10 + "\x01"  # 10 continuation bytes
      reader = Bcs::Reader.new(large_encoding)
      expect { described_class.decode(reader) }.to raise_error(Bcs::DeserializationError)
    end
  end

  describe "encoding efficiency" do
    it "uses minimal bytes for each value" do
      expected_sizes = {
        0 => 1,
        127 => 1,
        128 => 2,
        16383 => 2,
        16384 => 3,
        2097151 => 3,
        2097152 => 4,
        268435455 => 4,
        268435456 => 5
      }

      expected_sizes.each do |value, expected_size|
        encoded = described_class.encode_bytes(value)
        expect(encoded.length).to eq(expected_size), "Incorrect size for value #{value}"
      end
    end
  end
end