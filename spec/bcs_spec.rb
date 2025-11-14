# frozen_string_literal: true

require "spec_helper"

RSpec.describe Bcs do
  describe "primitive types" do
    describe "u8" do
      let(:type) { Bcs.u8 }

      it "serializes and deserializes values" do
        [0, 1, 127, 255].each do |value|
          bytes = type.serialize(value)
          expect(bytes.length).to eq(1)
          expect(type.deserialize(bytes)).to eq(value)
        end
      end

      it "validates range" do
        expect { type.serialize(-1) }.to raise_error(Bcs::ValidationError)
        expect { type.serialize(256) }.to raise_error(Bcs::ValidationError)
      end
    end

    describe "u16" do
      let(:type) { Bcs.u16 }

      it "serializes and deserializes values" do
        [0, 1, 255, 65535].each do |value|
          bytes = type.serialize(value)
          expect(bytes.length).to eq(2)
          expect(type.deserialize(bytes)).to eq(value)
        end
      end
    end

    describe "u32" do
      let(:type) { Bcs.u32 }

      it "serializes and deserializes values" do
        [0, 1, 65535, 4294967295].each do |value|
          bytes = type.serialize(value)
          expect(bytes.length).to eq(4)
          expect(type.deserialize(bytes)).to eq(value)
        end
      end
    end

    describe "u64" do
      let(:type) { Bcs.u64 }

      it "serializes and deserializes values" do
        [0, 1, 4294967295, 18446744073709551615].each do |value|
          bytes = type.serialize(value)
          expect(bytes.length).to eq(8)
          expect(type.deserialize(bytes)).to eq(value)
        end
      end
    end

    describe "bool" do
      let(:type) { Bcs.bool }

      it "serializes and deserializes boolean values" do
        expect(type.deserialize(type.serialize(true))).to eq(true)
        expect(type.deserialize(type.serialize(false))).to eq(false)
      end

      it "serializes to single byte" do
        expect(type.serialize(true)).to eq("\x01")
        expect(type.serialize(false)).to eq("\x00")
      end
    end

    describe "string" do
      let(:type) { Bcs.string }

      it "serializes and deserializes strings" do
        test_strings = ["", "hello", "你好", "🚀", "a" * 1000]
        test_strings.each do |str|
          bytes = type.serialize(str)
          deserialized = type.deserialize(bytes)
          expect(deserialized).to eq(str)
        end
      end

      it "includes length prefix" do
        bytes = type.serialize("hello")
        expect(bytes[0]).to eq(5)  # Length prefix
        expect(bytes[1..-1]).to eq("hello")
      end
    end

    describe "fixed bytes" do
      let(:type) { Bcs.bytes(4) }

      it "serializes and deserializes byte arrays" do
        test_arrays = [
          [0, 1, 2, 3],
          [255, 254, 253, 252],
          "ABCD"
        ]

        test_arrays.each do |arr|
          bytes = type.serialize(arr)
          expect(bytes.length).to eq(4)
          deserialized = type.deserialize(bytes)
          expect(deserialized.unpack('C*')).to eq(arr.is_a?(String) ? arr.unpack('C*') : arr)
        end
      end
    end

    describe "uleb128" do
      let(:type) { Bcs.uleb128 }

      it "encodes small numbers efficiently" do
        expect(type.serialize(0).length).to eq(1)
        expect(type.serialize(127).length).to eq(1)
      end

      it "encodes larger numbers with multiple bytes" do
        expect(type.serialize(128).length).to eq(2)
        expect(type.serialize(16383).length).to eq(2)
        expect(type.serialize(16384).length).to eq(3)
      end

      it "round-trips correctly" do
        [0, 1, 127, 128, 255, 256, 1000, 10000, 100000].each do |value|
          bytes = type.serialize(value)
          deserialized = type.deserialize(bytes)
          expect(deserialized).to eq(value)
        end
      end
    end
  end

  describe "complex types" do
    describe "vector" do
      let(:type) { Bcs.vector(Bcs.u8) }

      it "serializes and deserializes arrays" do
        test_arrays = [
          [],
          [1],
          [1, 2, 3, 4, 5],
          Array.new(100) { |i| i % 256 }
        ]

        test_arrays.each do |arr|
          bytes = type.serialize(arr)
          deserialized = type.deserialize(bytes)
          expect(deserialized).to eq(arr)
        end
      end

      it "includes length prefix" do
        bytes = type.serialize([1, 2, 3])
        expect(bytes.getbyte(0)).to eq(3)  # Length prefix
      end
    end

    describe "fixed array" do
      let(:type) { Bcs.fixed_array(3, Bcs.u16) }

      it "serializes and deserializes fixed size arrays" do
        test_arrays = [
          [0, 1, 2],
          [65535, 32768, 12345]
        ]

        test_arrays.each do |arr|
          bytes = type.serialize(arr)
          expect(bytes.length).to eq(6)  # 3 * 2 bytes
          deserialized = type.deserialize(bytes)
          expect(deserialized).to eq(arr)
        end
      end
    end

    describe "option" do
      let(:type) { Bcs.option(Bcs.u32) }

      it "handles None (nil) values" do
        bytes = type.serialize(nil)
        expect(bytes).to eq("\x00")  # None variant
        expect(type.deserialize(bytes)).to eq(nil)
      end

      it "handles Some values" do
        bytes = type.serialize(12345)
        expect(bytes[0]).to eq(1)  # Some variant
        expect(type.deserialize(bytes)).to eq(12345)
      end
    end

    describe "struct" do
      let(:type) do
        Bcs.struct("Person", {
          name: Bcs.string,
          age: Bcs.u8,
          active: Bcs.bool
        })
      end

      it "serializes and deserializes structs" do
        person = { name: "Alice", age: 30, active: true }
        bytes = type.serialize(person)
        deserialized = type.deserialize(bytes)
        expect(deserialized).to eq({ name: "Alice", age: 30, active: true })
      end

      it "handles symbol and string keys" do
        person1 = { name: "Bob", age: 25, active: false }
        person2 = { "name" => "Bob", "age" => 25, "active" => false }

        bytes1 = type.serialize(person1)
        bytes2 = type.serialize(person2)
        expect(bytes1).to eq(bytes2)

        expect(type.deserialize(bytes1)).to eq({ name: "Bob", age: 25, active: false })
      end
    end

    describe "enum" do
      let(:type) do
        Bcs.enum("Status", {
          pending: nil,
          approved: Bcs.string,
          rejected: Bcs.struct("Reason", { code: Bcs.u8, message: Bcs.string })
        })
      end

      it "handles unit variants" do
        bytes = type.serialize({ pending: true })
        expect(bytes).to eq("\x00")
        expect(type.deserialize(bytes)).to eq({ pending: true })
      end

      it "handles variants with data" do
        bytes = type.serialize({ approved: "John Doe" })
        expect(bytes[0]).to eq(1)  # Approved variant index
        expect(type.deserialize(bytes)).to eq({ approved: "John Doe" })
      end

      it "handles complex variants" do
        reason = { code: 404, message: "Not found" }
        bytes = type.serialize({ rejected: reason })
        expect(type.deserialize(bytes)).to eq({ rejected: reason })
      end
    end

    describe "tuple" do
      let(:type) { Bcs.tuple([Bcs.u8, Bcs.string, Bcs.bool]) }

      it "serializes and deserializes tuples" do
        tuple_data = [42, "answer", true]
        bytes = type.serialize(tuple_data)
        deserialized = type.deserialize(bytes)
        expect(deserialized).to eq([42, "answer", true])
      end
    end

    describe "map" do
      let(:type) { Bcs.map(Bcs.string, Bcs.u32) }

      it "serializes and deserializes maps" do
        map_data = { "apple" => 5, "banana" => 3, "cherry" => 10 }
        bytes = type.serialize(map_data)
        deserialized = type.deserialize(bytes)
        expect(deserialized).to eq(map_data)
      end
    end
  end

  describe "encoding formats" do
    let(:type) { Bcs.struct("Test", { value: Bcs.u64 }) }

    it "supports hex encoding/decoding" do
      value = { value: 123456789 }
      hex = type.to_hex(value)
      expect(hex.length).to eq(16)  # 8 bytes * 2 hex chars
      expect(type.from_hex(hex)).to eq(value)
    end

    it "supports base64 encoding/decoding" do
      value = { value: 987654321 }
      base64 = type.to_base64(value)
      expect(type.from_base64(base64)).to eq(value)
    end
  end

  describe "transform" do
    it "supports input transformations" do
      hex_type = Bcs.bytes(32).transform(
        input_proc: ->(hex_str) { [hex_str].pack('H*') },
        output_proc: ->(bytes) { bytes.unpack('H*').first }
      )

      hex_value = "a" * 64  # 32 bytes in hex
      bytes = hex_type.serialize(hex_value)
      deserialized = hex_type.deserialize(bytes)
      expect(deserialized).to eq(hex_value)
    end
  end

  describe "error handling" do
    it "raises errors for invalid data" do
      expect { Bcs.u8.serialize(-1) }.to raise_error(Bcs::ValidationError)
      expect { Bcs.u8.serialize(256) }.to raise_error(Bcs::ValidationError)
      expect { Bcs.bool.serialize("not_boolean") }.to raise_error(Bcs::ValidationError)
    end

    it "raises errors for malformed input" do
      expect { Bcs.u32.deserialize("short") }.to raise_error(Bcs::DeserializationError)
      expect { Bcs.string.deserialize("") }.to raise_error(Bcs::DeserializationError)  # Missing length
    end
  end
end