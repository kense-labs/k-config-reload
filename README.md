# k-config-reload

K0208 · 热加载 · **实验性实现** · [MIT](LICENSE) · [生态目录](https://github.com/kense-labs/kense/tree/main/ecosystem)

调用方触发重新加载普通文件，支持一行一个键值、空行和整行注释。以低层配置重建候选快照，比较值、顺序与来源，变化才递增版本。非法项、重复项、文件错误不覆盖旧快照。限 1 MiB、键 127 字节和值 1023 字节。假设单写入者原子替换，未提供自动监听和跨进程事务。

## 使用与验证

在消费项目运行 `k add kense-labs/k-config-reload` 和 `k lock`，然后在源码中使用 `import config_reload;`。

[实现](config_reload.k) · [端到端示例](tests/e2e.k) · [验证记录与反例](verification/README.md)

~~~sh
k install --locked --offline
k test --locked --offline
k verify
k build --locked --offline
~~~

三个初始文件、六种重载文本与四个层号，真实写入并检查快照版本、来源、回退与错误行号。端到端另测空文件、CRLF、重复键路径、文件消失和恢复。

[设计](DESIGN.md)、[接口草案](API.md)和[验收规划](ACCEPTANCE.md)保留立项时的约定。已验证边界以当前证据为准。
