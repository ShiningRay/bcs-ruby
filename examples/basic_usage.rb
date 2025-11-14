#!/usr/bin/env ruby
# frozen_string_literal: true

require_relative '../lib/bcs'

puts "=== BCS Ruby Gem 基础使用示例 ==="
puts

# 1. 基础类型示例
puts "1. 基础类型序列化:"
puts

# u8 类型
u8_type = Bcs.u8
u8_value = 255
u8_bytes = u8_type.serialize(u8_value)
puts "u8(255) -> #{u8_bytes.unpack('H*').first} (#{u8_bytes.length} bytes)"
deserialized_u8 = u8_type.deserialize(u8_bytes)
puts "反序列化: #{deserialized_u8}"
puts

# u64 类型
u64_type = Bcs.u64
u64_value = 18446744073709551615
u64_bytes = u64_type.serialize(u64_value)
puts "u64(#{u64_value}) -> #{u64_bytes.unpack('H*').first} (#{u64_bytes.length} bytes)"
deserialized_u64 = u64_type.deserialize(u64_bytes)
puts "反序列化: #{deserialized_u64}"
puts

# 字符串类型
string_type = Bcs.string
str_value = "Hello, 世界!"
str_bytes = string_type.serialize(str_value)
puts "string('#{str_value}') -> #{str_bytes.unpack('H*').first} (#{str_bytes.length} bytes)"
deserialized_str = string_type.deserialize(str_bytes)
puts "反序列化: #{deserialized_str}"
puts

# 2. 复杂类型示例
puts "2. 复杂类型序列化:"
puts

# 结构体
Person = Bcs.struct("Person", {
  name: Bcs.string,
  age: Bcs.u8,
  email: Bcs.option(Bcs.string)
})

person_data = {
  name: "张三",
  age: 30,
  email: "zhangsan@example.com"
}

person_bytes = Person.serialize(person_data)
puts "Person 结构体 -> #{person_bytes.unpack('H*').first} (#{person_bytes.length} bytes)"
deserialized_person = Person.deserialize(person_bytes)
puts "反序列化: #{deserialized_person.inspect}"
puts

# 枚举
Status = Bcs.enum("Status", {
  pending: nil,
  approved: Bcs.string,
  rejected: Bcs.struct("Reason", {
    code: Bcs.u16,
    message: Bcs.string
  })
})

# 不同枚举值
statuses = [
  { pending: true },
  { approved: "李四" },
  { rejected: { code: 404, message: "未找到" } }
]

statuses.each_with_index do |status, index|
  status_bytes = Status.serialize(status)
  puts "Status[#{index + 1}] -> #{status_bytes.unpack('H*').first}"
  deserialized = Status.deserialize(status_bytes)
  puts "反序列化: #{deserialized.inspect}"
  puts
end

# 3. 向量和数组
puts "3. 向量和数组:"
puts

# 动态向量
vector_type = Bcs.vector(Bcs.u32)
vector_data = [1, 2, 3, 4, 5]
vector_bytes = vector_type.serialize(vector_data)
puts "vector<u32>([1,2,3,4,5]) -> #{vector_bytes.unpack('H*').first}"
deserialized_vector = vector_type.deserialize(vector_bytes)
puts "反序列化: #{deserialized_vector.inspect}"
puts

# 固定数组
fixed_array_type = Bcs.fixed_array(3, Bcs.u16)
array_data = [1000, 2000, 3000]
array_bytes = fixed_array_type.serialize(array_data)
puts "fixed_array<3, u16>([1000,2000,3000]) -> #{array_bytes.unpack('H*').first}"
deserialized_array = fixed_array_type.deserialize(array_bytes)
puts "反序列化: #{deserialized_array.inspect}"
puts

# 4. 类型变换
puts "4. 类型变换:"
puts

# 将十六进制字符串地址转换为字节数组
Address = Bcs.bytes(32).transform(
  input_proc: ->(hex_str) { [hex_str.gsub(/^0x/, '')].pack('H*') },
  output_proc: ->(bytes) { "0x#{bytes.unpack('H*').first}" }
)

hex_address = "0x" + "a" * 64
addr_bytes = Address.serialize(hex_address)
puts "地址变换: #{hex_address} -> #{addr_bytes.unpack('H*').first}"
deserialized_addr = Address.deserialize(addr_bytes)
puts "反序列化: #{deserialized_addr}"
puts

# 5. Map 类型
puts "5. Map 类型:"
puts

balance_type = Bcs.map(Bcs.string, Bcs.u64)
balances = {
  "BTC" => 1000000,
  "ETH" => 2000000000000000000,
  "USDC" => 500000000
}

balance_bytes = balance_type.serialize(balances)
puts "余额映射 -> #{balance_bytes.unpack('H*').first} (#{balance_bytes.length} bytes)"
deserialized_balances = balance_type.deserialize(balance_bytes)
puts "反序列化: #{deserialized_balances.inspect}"
puts

# 6. 编码格式
puts "6. 多种编码格式:"
puts

Coin = Bcs.struct("Coin", {
  id: Bcs.bytes(32),
  value: Bcs.u64
})

coin_data = {
  id: Array.new(32, 0),
  value: 1000000
}

puts "原始字节: #{Coin.serialize(coin_data).unpack('H*').first}"
puts "十六进制: #{Coin.to_hex(coin_data)}"
puts "Base64: #{Coin.to_base64(coin_data)}"
puts

puts "=== 示例完成 ==="