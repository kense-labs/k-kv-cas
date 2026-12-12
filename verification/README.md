# 有限域契约验证

- 实现提交 `185da97d46c4e2b3322f8ee3833b5d05655b9dd1`，工具 `k v0.4.1-65-gaa152f5 (runtime ad0b647c1a57)`
- [端到端程序](../tests/e2e.k) 通过。验证范围为对 KB01 日志按键的最近修订执行条件写，可附带旧值检查。未写入的键修订为零，删除保留原删除修订，避免删除重建后旧请求覆盖新值。批量模式在同一视图核对全部修订后一次提交。调用方负责单写入者串行化、文件持久化及日志容量控制。未实现跨进程互斥、远程事务或数据库锁。
- [独立判据及枚举](model.k) 生成 448 个观察值，期望为真的有 20 个，为假的有 428 个。
- 输入边界为四种键状态、四个预期版本、四类值谓词、三个写入动作、两个目标修订及两键批量谓词组合。核对旧状态、值与失败批次不可见。另测删除重建、范围迭代、截断重开。未穷尽键冲突、并发或存储故障。
- 契约文件 SHA-256 为 `940fca3a046473d4b325e07ff54cdff02773bd510a7e53dec023c73fd023625c`。

## 结果

```text
states: 895 generated, 448 distinct, 0 left on queue, depth 2
actions (times enabled): Done=447 Evaluate=447
VERDICT: PASS
states: 897 generated, 449 distinct, 0 left on queue, depth 2
actions (times enabled): Done=448 Evaluate=448
VERDICT: PASS
```

TLC 穷举前 N−1 和全部 N 个观察值。每个编号由 K 测试程序的循环确定。每行包含编号、独立预期、实际判定与后置条件。模型校验判定相符且后置条件成立。检查对象是实际 K 代码在有限域内的结果表，不覆盖未枚举输入、真实并发交错、编译器正确性或外部服务行为。

## 反例

在临时副本把 `expected != previous` 改为 `expected < previous` 后，第 25 号观察值出现反例。预期 0，实际 1，后置条件 0。模型中反转 Observed 判断也触发 ContractHolds 违规。原始源码未被更改。

## 复核

运行 `k run tests/e2e.k` 和 `k run verification/model.k`。正式复核使用 kense 主仓库的 [验证脚本](https://github.com/kense-labs/kense/blob/main/ecosystem/verify.py) 和 dmoka/skills 的 model-check-design 工具。
