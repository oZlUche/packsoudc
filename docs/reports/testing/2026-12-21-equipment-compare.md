# 云端 10 · Q112 实际换装比较

基线 #2784，分支 `codex/cloud-compare-10`。依据[总体设计 Q112、Q57～59](../../plans/2026-12-13-game-design-roadmap.md)。入口为出征背包的 DPS 签。点击固定，移动装备，再悬停读取。再次点击清除。默认不固定，解绑旅程时清除，无存档字段。主 Codex 负责 StatsStrip 与 equipment_comparison 的局部接线和验收。

## 最小路径与边界

皮革包内把磨刀石贴在短剑旁，点 DPS，再移走磨刀石。全盘估算输出和负重下降，余格增加，移出实例和失去的联动各列一次。放回后差异消失。固定后比较只读取现有编译结果，不模拟战斗，不改物品。比较含生命上限、耐力消耗及恢复、估算 DPS、重量和余格。箭头仅表增减。仅比较实际摆放，未实现拖动中假设替换、全属性逐项展开或所有条件效果的来源追踪。

Godot 4.7.1 无网隔离副本导入，原稿先审查。执行 `--headless --script res://tests/run_tests.gd -- equipment_compare stats_strip_216 test_compiler.gd`。[三套件首轮 180 项通过](2026-12-21-equipment-compare/check.txt)。[原版数值栏对照](2026-12-21-equipment-compare/base.txt)仅运行后两套件，163 项通过，两组退出都报 ObjectDB、资源和 RID 未释放，数量有差异，未确定根因。增加新联动、英文和解绑用例后[单跑 equipment_compare](2026-12-21-equipment-compare/only.txt) 21 项通过，无退出告警。断言数有重叠。用真实 InventoryPanel、RunState、棋盘信号和鼠标按钮事件验证，未人工检查屏幕截断、物理鼠标命中或长列表。无预期负向异常。

## 并行开发

派前登记双方，核验模型清单。按 [LiteLLM](https://github.com/BerriAI/litellm/blob/main/model_prices_and_context_window.json) 每百万输入输出 1.32/3.96 和 4/20 美元，按 5000 输入、65536 和 32768 输出，各预留不超过 0.27 和 0.68 美元。以下为验收通过模块 API 成本估算，不是实付账单。

- [DeepSeek V4 Pro low](2026-12-21-equipment-compare/deepseek.json) 53.193 秒，182 输入未命中，4488 输出含推理 4188。估算 0.01801272 美元，按用户提供的北京空闲档约 0.061407 元，两种口径不累加。按 UID 差集保留同名物件，处理重复和丢失边。主 Codex 为兼容未类型化测试数组移除强转一次。
- [Opus 5.5](2026-12-21-equipment-compare/claude.json) 11.269 秒，421 输入，1362 输出含思考 793。估算 0.028924 美元。值快照不持有活动物件。题面按有向关系处理，审查发现编译器双向登记同一邻接，主 Codex 改为规范化无向对一次，属接口定义修正。

均正常停止、范围合规，无接口故障和付费重试。两份均在运行前调整，未测原样通过率。用户人工修改 0 分钟。延续现有比例。
