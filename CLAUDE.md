# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## 项目概述

BCS (Binary Canonical Serialization) 是一个用于区块链应用的序列化格式，特别是为 Move 语言设计。这个项目包含两个实现：
- TypeScript/JavaScript 实现用于 Node.js 和浏览器环境
- Ruby gem 实现用于 Ruby 应用

## 构建和开发命令

### TypeScript 部分 (主实现)
```bash
# 构建项目
pnpm build

# 清理构建文件
pnpm clean

# 运行测试
pnpm test
pnpm test:watch

# 代码检查和格式化
pnpm lint
pnpm lint:fix
pnpm prettier:check
pnpm prettier:fix

# 开发模式（监听文件变化）
pnpm dev
```

### Ruby 部分
```bash
# 运行测试
rake spec

# 代码风格检查
rake rubocop

# 生成文档
rake rdoc

# 默认任务（运行测试和代码检查）
rake default

# 安装 gem 到本地
bundle exec rake install

# 发布新版本
bundle exec rake release
```

## 代码架构

### TypeScript 实现 (src/)
- `src/index.ts` - 主入口点，导出所有公共 API
- `src/bcs.ts` - 核心序列化逻辑
- `src/bcs-type.ts` - 类型系统基类和接口定义
- `src/types.ts` - 类型定义和推断
- `src/reader.ts` - 反序列化读取器
- `src/writer.ts` - 序列化写入器
- `src/uleb.ts` - ULEB128 编码实现
- `src/utils.ts` - 工具函数

### Ruby 实现 (lib/)
- `lib/bcs.rb` - 主模块，包含所有类型定义和序列化逻辑
- `lib/bcs/reader.rb` - 反序列化读取器
- `lib/bcs/writer.rb` - 序列化写入器
- `lib/bcs/type.rb` - 类型系统基类
- `lib/bcs/uleb.rb` - ULEB128 编码实现
- `lib/bcs/version.rb` - 版本信息

## BCS 类型系统

BCS 支持以下基本类型：
- 无符号整数：u8, u16, u32, u64, u128, u256
- 布尔值：bool
- 字符串：string (UTF-8)
- 固定字节数组：bytes(n)
- ULEB128 编码整数：uleb128

复杂类型：
- 向量/动态数组：vector(T)
- 固定数组：fixed_array(n, T)
- 可选值：option(T)
- 结构体：struct(name, fields)
- 枚举：enum(name, variants)
- 元组：tuple([T1, T2, ...])
- 映射：map(K, V)

## 格式支持

BCS 支持多种输出格式：
- 原始字节数组
- 十六进制字符串 (hex)
- Base64 编码字符串
- Base58 编码字符串 (通过 @mysten/utils)

## 测试策略

TypeScript 使用 Vitest 进行测试和类型检查，Ruby 使用 RSpec 进行测试。两个实现都应该是兼容的，可以相互序列化/反序列化数据。

## 重要注意事项

- BCS 是规范化的序列化格式，相同的输入总是产生相同的输出
- 所有整数类型都是无符号的
- 字符串使用 UTF-8 编码
- 枚举使用 ULEB128 编码变体索引
- 向量和映射的元素顺序在序列化时保留