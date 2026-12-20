# k-config-reload

K0208 · 热加载 · **v0.2.0** · K `>=0.8.5` · [MIT](LICENSE) · [生态目录](https://github.com/kense-labs/kense/tree/main/ecosystem)

调用方触发重新加载普通文件，支持一行一个键值、空行和整行注释。以低层配置重建候选快照，比较值、顺序与来源，变化才递增版本。非法项、重复项、文件错误不覆盖旧快照。限 1 MiB、键 127 字节和值 1023 字节。假设单写入者原子替换，未提供自动监听和跨进程事务。

## 架构与安装

公开接口与实现位于 [`config_reload.k`](config_reload.k)。

在消费项目运行以下命令安装并锁定兼容版本，随后在源码中 `import config_reload;`：

```sh
k add kense-labs/k-config-reload --version "^0.2.0"
k lock
k audit
```

## 本地验证与版本演进

[实现](config_reload.k) · [端到端测试](tests/e2e.k) · [形式化验证与反例](verification/README.md) · [变更日志](CHANGELOG.md)

```sh
k task ci
# 或分步执行：
k install --locked --offline
k test --locked --offline
k verify
k build --locked --offline
k publish --dry-run
```

验证域：三个初始文件、六种重载文本与四个层号，真实写入并检查快照版本、来源、回退与错误行号。端到端另测空文件、CRLF、重复键路径、文件消失和恢复。

[设计](DESIGN.md)、[接口草案](API.md)与[验收规划](ACCEPTANCE.md)保留立项约定；版本演进遵循 [SemVer 2.0.0](https://github.com/kense-labs/kense/blob/main/ecosystem/VERSIONING.md)。
