# k-kv-cas

K0635 · 条件写接口 · **实验性实现** · [MIT](LICENSE) · [生态目录](https://github.com/kense-labs/kense/tree/main/ecosystem)

对 KB01 日志按键的最近修订执行条件写，可附带旧值检查。未写入的键修订为零，删除保留原删除修订，避免删除重建后旧请求覆盖新值。批量模式在同一视图核对全部修订后一次提交。调用方负责单写入者串行化、文件持久化及日志容量控制。未实现跨进程互斥、远程事务或数据库锁。

## 使用与验证

在消费项目运行 `k add kense-labs/k-kv-cas` 和 `k lock`，然后在源码中使用 `import kv_cas;`。

[实现](kv_cas.k) · [端到端示例](tests/e2e.k) · [验证记录与反例](verification/README.md)

~~~sh
k install --locked --offline
k test --locked --offline
k verify
k build --locked --offline
~~~

四种键状态、四个预期版本、四类值谓词、三个写入动作、两个目标修订及两键批量谓词组合。核对旧状态、值与失败批次不可见。另测删除重建、范围迭代、截断重开。未穷尽键冲突、并发或存储故障。

[设计](DESIGN.md)、[接口草案](API.md)和[验收规划](ACCEPTANCE.md)保留立项时的约定。已验证边界以当前证据为准。
