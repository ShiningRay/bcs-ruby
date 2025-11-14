#!/usr/bin/env ruby
# frozen_string_literal: true

require_relative '../lib/bcs'

puts "=== 区块链交易示例 ==="
puts

# 定义地址类型（32字节，十六进制字符串表示）
Address = Bcs.bytes(32).transform(
  input_proc: ->(hex_str) { [hex_str.gsub(/^0x/, '')].pack('H*') },
  output_proc: ->(bytes) { "0x#{bytes.unpack('H*').first}" }
)

# 定义币类型
Coin = Bcs.struct("Coin", {
  id: Bcs.bytes(32),
  value: Bcs.u64
})

# 定义交易类型
Transaction = Bcs.struct("Transaction", {
  sender: Address,
  receiver: Address,
  amount: Bcs.u64,
  fee: Bcs.u64,
  coins: Bcs.vector(Coin),
  timestamp: Bcs.u64,
  memo: Bcs.option(Bcs.string)
})

# 定义交易状态枚举
TransactionStatus = Bcs.enum("TransactionStatus", {
  pending: nil,
  confirmed: Bcs.struct("Confirmation", {
    block_height: Bcs.u64,
    block_hash: Bcs.bytes(32)
  }),
  failed: Bcs.struct("Failure", {
    code: Bcs.u16,
    message: Bcs.string
  })
})

# 定义区块类型
Block = Bcs.struct("Block", {
  hash: Bcs.bytes(32),
  height: Bcs.u64,
  timestamp: Bcs.u64,
  transactions: Bcs.vector(Transaction),
  validator: Address,
  signature: Bcs.bytes(64)
})

puts "1. 创建并序列化单个交易:"
puts

# 创建一个交易
transaction = {
  sender: "0x" + "1" * 64,
  receiver: "0x" + "2" * 64,
  amount: 1000000000,  # 10亿
  fee: 1000000,        # 100万
  coins: [
    { id: ["0x" + "3" * 64].pack('H*'), value: 500000000 },
    { id: ["0x" + "4" * 64].pack('H*'), value: 500000001 }
  ],
  timestamp: Time.now.to_i,
  memo: "Payment for services"
}

# 序列化交易
tx_bytes = Transaction.serialize(transaction)
tx_hex = Transaction.to_hex(transaction)

puts "交易大小: #{tx_bytes.length} 字节"
puts "交易十六进制: #{tx_hex[0..80]}..."
puts

# 反序列化交易
deserialized_tx = Transaction.deserialize(tx_bytes)
puts "反序列化成功: #{deserialized_tx[:amount] == 1000000000}"
puts

puts "2. 创建交易状态:"
puts

# 不同状态的交易
pending_tx = { pending: true }
confirmed_tx = {
  confirmed: {
    block_height: 12345,
    block_hash: ["0x" + "5" * 64].pack('H*')
  }
}
failed_tx = {
  failed: {
    code: 400,
    message: "Insufficient balance"
  }
}

[pending_tx, confirmed_tx, failed_tx].each_with_index do |status, index|
  status_hex = TransactionStatus.to_hex(status)
  puts "状态 #{index + 1}: #{status_hex}"
  deserialized_status = TransactionStatus.from_hex(status_hex)
  puts "反序列化: #{deserialized_status.inspect}"
  puts
end

puts "3. 创建区块:"
puts

# 创建多个交易
transactions = []
3.times do |i|
  tx = transaction.dup
  tx[:sender] = "0x" + "#{i + 1}" * 64
  tx[:receiver] = "0x" + "#{i + 2}" * 64
  tx[:amount] = 1000000000 * (i + 1)
  transactions << tx
end

# 创建区块
block = {
  hash: ["0x" + "a" * 64].pack('H*'),
  height: 12345,
  timestamp: Time.now.to_i,
  transactions: transactions,
  validator: "0x" + "b" * 64,
  signature: ["0x" + "c" * 128].pack('H*')
}

# 序列化区块
block_bytes = Block.serialize(block)
block_hex = Block.to_hex(block)

puts "区块大小: #{block_bytes.length} 字节"
puts "区块包含交易数: #{block[:transactions].length}"
puts "区块十六进制 (前100字符): #{block_hex[0..100]}..."
puts

# 反序列化区块
deserialized_block = Block.from_hex(block_hex)
puts "反序列化区块高度: #{deserialized_block[:height]}"
puts "反序列化交易数量: #{deserialized_block[:transactions].length}"
puts

puts "4. 性能测试:"
puts

# 测试大量交易的性能
large_transactions = []
1000.times do |i|
  tx = transaction.dup
  tx[:sender] = "0x" + sprintf("%064d", i)
  tx[:receiver] = "0x" + sprintf("%064d", i + 1)
  tx[:amount] = i + 1
  large_transactions << tx
end

start_time = Time.now
large_block = block.dup
large_block[:transactions] = large_transactions
large_bytes = Block.serialize(large_block)
serialize_time = Time.now - start_time

start_time = Time.now
deserialized_large = Block.deserialize(large_bytes)
deserialize_time = Time.now - start_time

puts "序列化 #{large_transactions.length} 个交易耗时: #{(serialize_time * 1000).round(2)}ms"
puts "反序列化 #{large_transactions.length} 个交易耗时: #{(deserialize_time * 1000).round(2)}ms"
puts "区块大小: #{(large_bytes.length / 1024.0).round(2)}KB"
puts

puts "5. 数据兼容性验证:"
puts

# 验证相同数据的不同编码格式一致
test_coin = { id: Array.new(32, 42), value: 123456789 }

hex_encoded = Coin.to_hex(test_coin)
base64_encoded = Coin.to_base64(test_coin)
raw_bytes = Coin.serialize(test_coin)

from_hex = Coin.from_hex(hex_encoded)
from_base64 = Coin.from_base64(base64_encoded)

puts "原始数据: #{test_coin.inspect}"
puts "十六进制编码后反序列化: #{from_hex.inspect}"
puts "Base64编码后反序列化: #{from_base64.inspect}"
puts "数据一致性: #{from_hex == from_base64 && from_hex == test_coin}"
puts

puts "=== 区块链示例完成 ==="