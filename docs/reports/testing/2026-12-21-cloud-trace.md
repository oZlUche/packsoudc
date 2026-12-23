# 云端开发 01 · 拖放回放核查工具

基线 `3d3298d99c6943b88c4007db510216edd118d3c2`，分支 `codex/cloud-inventory-trace-01`。独立读取 [MOD-672 实测 JSON](2026-12-21-mod-670-672/672.json)，忽略采集器自己写的 audit、fails 和 risks。两家仅各收一份接口需求，分工不同，无跨卡依赖。主 Codex 负责命令行、接线、复核和回归，不改宿主和开发候选。

| 工作与交付文件 | 请求耗时 | 输入 / 输出 token | 估算美元 | 首稿审查与处理 |
|---|---:|---:|---:|---|
| [Claude Sonnet 5.5](2026-12-21-cloud-trace/claude.json) · [事件顺序和回调手持状态](../../../tools/inventory_trace/events.gd) | 29.137 秒 | 451 / 4096，含思考 2542 | 0.041862 | 达输出上限，原稿截断无法运行。保留结构、类型及手持校验，主 Codex 补全返回值、单件接手与多件顶替约束。 |
| [DeepSeek V4 Pro](2026-12-21-cloud-trace/deepseek.json) · [跨帧物品归属](../../../tools/inventory_trace/ownership.gd) | 6.799 秒 | 309 / 555 | 0.00260568 | 原稿功能用例通过，清单线性查找和全量排序未达到复杂度要求。主 Codex 改为复用字典索引，仅对异常 UID 排序。 |

各一次，无缓存命中，无重试。两份均遵守文件范围，严格首轮交付各 0/1，整合修订各一次。主 Codex 改码合计约 1 分钟，未安排人工改码。无接口故障。两家官方模型列表认证通过，按 [LiteLLM](https://github.com/BerriAI/litellm/blob/main/model_prices_and_context_window.json) 当次费率每百万输入/输出 2/10、1.32/3.96 美元估算，非账单。两项任务不同，不能用时长直接排名。保留各半试用。

## 使用与验证

Godot 4.7.1，Bubblewrap 隔离，副本仅含最小项目、审查后的工具和采集数据。以下命令从仓库根执行，第二条预期退出 1。

```bash
godot --headless --script tools/inventory_trace/test_trace.gd
godot --headless --script tools/inventory_trace/audit.gd -- docs/reports/testing/2026-12-21-mod-670-672/672.json
```

- [最终回归](2026-12-21-cloud-trace/trace-tests.log) 25/25，退出 0。含非法事件、跨容器重复、额外且重复、同容器重复、帧缺失和 64 位相邻整数。JSON 数字限安全整数范围，内部整数接口支持 64 位。
- [实际回放](2026-12-21-cloud-trace/trace-result.log) 两轮共 20 组，160 帧。16 组视口未报归属或回调错误。人工断开地面接收的负例每轮从 resolved 到 regrab_cancel 连续四帧缺 UID 10，合计八条记录，对应两次丢失。未见脚本错误。
- 命令行要求非空 rounds，每轮含 live、constructed 两组非空场景字典，场景按 672 的八帧格式提供。退出 0 表示所查项目通过，1 表示发现异常，2 表示文件或结构无效。仅校验事件协议与归属，未覆盖动画起点、真实仓库页面或完整游戏。672 起点问题和 668 P1 仍保留，修复暂停。
