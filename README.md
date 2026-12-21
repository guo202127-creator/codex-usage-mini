# Codex Mini

macOS 中文菜单栏用量面板。菜单栏从左到右显示 Codex 5 小时和每周剩余额度。点击查看已用比例、重置时间，以及今天、近 7 天或近 30 天的本机对话用量。

<img src="preview.png" width="376" alt="Codex Mini 面板示例，使用虚构数据">

## 构建和启动

需要 macOS 14 及以上、Xcode Command Line Tools（swiftc 和 /usr/bin/python3）、已登录的 Codex CLI，以及安装在 /Applications/CodexBar.app 的 [CodexBar](https://github.com/steipete/CodexBar)。开发时使用 CodexBar 0.87.0。

```sh
./build.sh
open "build/Codex Mini.app"
```

可以将构建好的应用移到“应用程序”，并在系统设置的“登录项”中添加。无需打开 CodexBar 的菜单栏界面，请保留应用本体。

## 数据说明

- 每 5 分钟自动刷新，也可点右上角刷新。额度由 CodexBarCLI 调用本机 Codex CLI 读取。
- 美元金额是本机使用量按 API 标价计算的估值，不代表订阅账单。其他设备的任务可能计入账号额度，但不会出现在本机明细中。
- 任务以对话为单位，按估价降序排列。Token 数包括缓存输入，明细经四舍五入。订阅额度无法精确按任务分摊。
- 本机读取 ~/.codex/session_index.jsonl 匹配对话标题。分享面板截图前请检查是否含敏感标题。
- 对话列表依赖 CodexBarCLI 的文本格式。若升级后明细缺失，请检查其 cost --group-by session 输出。
