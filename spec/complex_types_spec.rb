# frozen_string_literal: true

require "spec_helper"

RSpec.describe "BCS Complex Type Examples" do
  describe "cryptocurrency transaction structure" do
    let(:address_type) do
      Bcs.bytes(32).transform(
        input_proc: ->(hex_str) { [hex_str.gsub(/^0x/, '')].pack('H*') },
        output_proc: ->(bytes) { "0x#{bytes.unpack('H*').first}" }
      )
    end

    let(:coin_type) do
      Bcs.struct("Coin", {
        id: Bcs.bytes(32),
        value: Bcs.u64
      })
    end

    let(:transaction_type) do
      Bcs.struct("Transaction", {
        sender: address_type,
        receiver: address_type,
        amount: Bcs.u64,
        fee: Bcs.u64,
        coins: Bcs.vector(coin_type),
        timestamp: Bcs.u64
      })
    end

    it "handles complex transaction data" do
      sender_addr = "0x" + "1" * 64
      receiver_addr = "0x" + "2" * 64
      coin_id = "0x" + "3" * 64

      transaction = {
        sender: sender_addr,
        receiver: receiver_addr,
        amount: 1000000000,
        fee: 1000000,
        coins: [
          { id: [coin_id.gsub(/^0x/, '')].pack('H*'), value: 500000000 },
          { id: [coin_id.gsub(/^0x/, '')].pack('H*'), value: 500000001 }
        ],
        timestamp: 1640995200  # 2022-01-01
      }

      bytes = transaction_type.serialize(transaction)
      deserialized = transaction_type.deserialize(bytes)

      # Transform addresses back to hex format for comparison
      deserialized[:sender] = "0x#{deserialized[:sender].unpack('H*').first}"
      deserialized[:receiver] = "0x#{deserialized[:receiver].unpack('H*').first}"
      deserialized[:coins].each do |coin|
        coin[:id] = "0x#{coin[:id].unpack('H*').first}"
      end

      expect(deserialized[:sender]).to eq(sender_addr)
      expect(deserialized[:receiver]).to eq(receiver_addr)
      expect(deserialized[:amount]).to eq(1000000000)
      expect(deserialized[:coins].length).to eq(2)
    end
  end

  describe "recursive data structures" do
    it "handles recursive linked list using lazy evaluation" do
      # Simulate a linked list: Node { value: u32, next: Option<Node> }
      # Note: This is a simplified version since true recursion requires special handling

      node_type = Bcs.struct("Node", {
        value: Bcs.u32,
        next_index: Bcs.u32  # Using index instead of true recursion for this example
      })

      list_type = Bcs.vector(node_type)

      linked_list = [
        { value: 1, next_index: 1 },
        { value: 2, next_index: 2 },
        { value: 3, next_index: 0xFFFFFFFF }  # End marker
      ]

      bytes = list_type.serialize(linked_list)
      deserialized = list_type.deserialize(bytes)
      expect(deserialized).to eq(linked_list)
    end
  end

  describe "nested structures" do
    let(:address_type) { Bcs.bytes(20) }
    let(:balance_type) { Bcs.u128 }

    let(:account_type) do
      Bcs.struct("Account", {
        address: address_type,
        balances: Bcs.map(Bcs.string, balance_type),
        nonce: Bcs.u64,
        permissions: Bcs.vector(Bcs.string)
      })
    end

    it "handles deeply nested structures" do
      account = {
        address: Array.new(20, 0),
        balances: {
          "ETH" => 1000000000000000000,
          "USDC" => 200000000000,
          "DAI" => 500000000000
        },
        nonce: 42,
        permissions: ["transfer", "approve", "burn"]
      }

      bytes = account_type.serialize(account)
      deserialized = account_type.deserialize(bytes)
      expect(deserialized).to eq(account)
    end
  end

  describe "enum with complex variants" do
    let(:message_type) do
      Bcs.enum("Message", {
        ping: nil,
        pong: nil,
        text: Bcs.string,
        binary: Bcs.vector(Bcs.u8),
        request: Bcs.struct("Request", {
          method: Bcs.string,
          params: Bcs.vector(Bcs.string)
        }),
        response: Bcs.struct("Response", {
          status: Bcs.u16,
          data: Bcs.option(Bcs.string)
        })
      })
    end

    it "handles all enum variants" do
      messages = [
        { ping: true },
        { pong: true },
        { text: "Hello, World!" },
        { binary: [0x48, 0x65, 0x6c, 0x6c, 0x6f] },
        { request: { method: "GET", params: ["api", "v1", "users"] } },
        { response: { status: 200, data: "Success" } },
        { response: { status: 404, data: nil } }
      ]

      messages.each do |message|
        bytes = message_type.serialize(message)
        deserialized = message_type.deserialize(bytes)
        expect(deserialized).to eq(message)
      end
    end
  end

  describe "performance with large data" do
    it "handles large arrays efficiently" do
      large_array = Array.new(10000) { |i| i % 256 }
      vector_type = Bcs.vector(Bcs.u8)

      start_time = Time.now
      bytes = vector_type.serialize(large_array)
      serialize_time = Time.now - start_time

      start_time = Time.now
      deserialized = vector_type.deserialize(bytes)
      deserialize_time = Time.now - start_time

      expect(deserialized).to eq(large_array)
      expect(serialize_time).to be < 1.0  # Should be under 1 second
      expect(deserialize_time).to be < 1.0  # Should be under 1 second
    end

    it "handles large strings efficiently" do
      large_string = "A" * 100000
      string_type = Bcs.string

      bytes = string_type.serialize(large_string)
      expect(bytes.length).to eq(large_string.length + 5)  # String + ULEB128 length

      deserialized = string_type.deserialize(bytes)
      expect(deserialized).to eq(large_string)
    end
  end

  describe "type transformation examples" do
    it "transforms between different number representations" do
      # Transform between seconds and milliseconds
      timestamp_ms_type = Bcs.u64.transform(
        input_proc: ->(seconds) { seconds * 1000 },
        output_proc: ->(milliseconds) { milliseconds / 1000 },
        new_name: "timestamp_ms"
      )

      seconds = 1640995200  # Unix timestamp in seconds
      bytes = timestamp_ms_type.serialize(seconds)
      deserialized = timestamp_ms_type.deserialize(bytes)
      expect(deserialized).to eq(seconds)

      # Verify internal representation is in milliseconds
      internal_reader = Bcs::Reader.new(bytes)
      internal_value = internal_reader.read_u64
      expect(internal_value).to eq(seconds * 1000)
    end

    it "transforms complex objects" do
      # Transform between different date representations
      date_type = Bcs.struct("Date", {
        year: Bcs.u16,
        month: Bcs.u8,
        day: Bcs.u8
      }).transform(
        input_proc: ->(date_str) {
          # Parse "YYYY-MM-DD" format
          year, month, day = date_str.split('-').map(&:to_i)
          { year: year, month: month, day: day }
        },
        output_proc: ->(date_hash) {
          # Format as "YYYY-MM-DD"
          sprintf("%04d-%02d-%02d", date_hash[:year], date_hash[:month], date_hash[:day])
        },
        new_name: "date_string"
      )

      date_string = "2024-01-15"
      bytes = date_type.serialize(date_string)
      deserialized = date_type.deserialize(bytes)
      expect(deserialized).to eq(date_string)
    end
  end
end