# 有限域契约验证

- 实现提交 `3d68f064134fdccb148806cc4e4330b539a44098`，工具 `k v0.4.1-65-gaa152f5 (runtime ad0b647c1a57)`
- [端到端程序](../tests/e2e.k) 通过。验证范围为调用方触发重新加载普通文件，支持一行一个键值、空行和整行注释。以低层配置重建候选快照，比较值、顺序与来源，变化才递增版本。非法项、重复项、文件错误不覆盖旧快照。限 1 MiB、键 127 字节和值 1023 字节。假设单写入者原子替换，未提供自动监听和跨进程事务。
- [独立判据及枚举](model.k) 生成 72 个观察值，期望为真的有 36 个，为假的有 36 个。
- 输入边界为三个初始文件、六种重载文本与四个层号，真实写入并检查快照版本、来源、回退与错误行号。端到端另测空文件、CRLF、重复键路径、文件消失和恢复。
- 契约文件 SHA-256 为 `13f46daa00b01023fd7f9e420ccdef3a3fa8fb06b4490de4dd9e75d3c9d11106`。

## 结果

```text
states: 143 generated, 72 distinct, 0 left on queue, depth 2
actions (times enabled): Done=71 Evaluate=71
VERDICT: PASS
states: 145 generated, 73 distinct, 0 left on queue, depth 2
actions (times enabled): Done=72 Evaluate=72
VERDICT: PASS
```

TLC 穷举前 N−1 和全部 N 个观察值。每个编号由 K 测试程序的循环确定。每行包含编号、独立预期、实际判定与后置条件。模型校验判定相符且后置条件成立。检查对象是实际 K 代码在有限域内的结果表，不覆盖未枚举输入、真实并发交错、编译器正确性或外部服务行为。

## 反例

在临时副本把 `if same { return 5; }` 改为 `if same { return 0; }` 后，第 0 号观察值出现反例。预期 1，实际 1，后置条件 0。模型中反转 Observed 判断也触发 ContractHolds 违规。原始源码未被更改。

## 复核

运行 `k run tests/e2e.k` 和 `k run verification/model.k`。正式复核使用 kense 主仓库的 [验证脚本](https://github.com/kense-labs/kense/blob/main/ecosystem/verify.py) 和 dmoka/skills 的 model-check-design 工具。
