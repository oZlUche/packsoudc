# 云端游戏功能 01 · 单件出售收益提示

基线 main `d5742260955a35289627c96cf52ce03344d69f60`，分支 `codex/cloud-unit-price-01`。按[出售收益审查](../../plans/2026-12-17-item-resale.md)的两种独立口径，在基地仓库、包架和出发准备的单件出售按钮上悬停，可比较每格和每单位基础重量的回收金币。将两项比率放入按钮提示是本批界面选择。按当前单件实际报价计算，基础重量沿用 ItemWeight.of，不含局内减重。零重量省略第二项。保留禁售原因和二次确认，未改价格、交易流程、批量或局内交易。

| 独立分工 | 秒 | 输入 / 输出 token | 估算美元 | 审查 |
|---|---:|---:|---:|---|
| [Sonnet 5.5](2026-12-21-cloud-unit-price/claude.json) · [单件报价换算](../../../core/inventory/sale_rates.gd) | 1.349 | 164 / 112 | 0.001448 | 两个分母独立判定，零价保留，负价隐藏，展示前保留精度 |
| [DeepSeek V4 Pro](2026-12-21-cloud-unit-price/deepseek.json) · [中英文提示](../../../ui/widgets/sale_hint.gd) | 2.666 | 142 / 130 | 0.00070224 | 按固定顺序拼接非缺失项，保留两位小数，无多余分隔符 |

主 Codex 指定接口与文件，各用一次独立请求，均正常结束，无重试或接口故障。选择 Sonnet 处理金额与分母边界，DeepSeek 处理固定格式。两份纯函数只依赖参数，符合范围，补文件末尾换行。主 Codex 在 ItemActions.sell、TipButton.make 接线并编写测试。按两家认证模型列表和 [LiteLLM 费率表](https://github.com/BerriAI/litellm/blob/main/model_prices_and_context_window.json) 每百万输入/输出 2/10、1.32/3.96 美元估算，合计 0.00215024 美元，实际以供应商账单为准。未做 Opus 对照。

## 隔离复验

Godot 4.7.1，Bubblewrap 断网、清空环境变量，导入基线副本和审查后的本批文件。

```bash
godot --headless --import
godot --headless --script res://tests/run_tests.gd -- sale_rates item_actions_230 sell_tools_268 base_warehouse_178
```

4 套件 221 项断言通过，新增 13 项覆盖中英文本、无报价、零价、零重、锁定原因、购买不受影响、长剑按钮及真实基地包架出售到账。两份原稿各首次验收通过 1/1，返工 0 次，用户人工修改 0 分钟。未覆盖手动悬停的视觉位置、全量回归及局内商人。没有新增失败或预期负向报错。

原版两处接线文件还原、仅跑原有三套件时 208 项通过。两次均见 sell_tools_268 锚点警告、退出时 9471 个 ObjectDB 实例和 4192 个资源仍在使用，数量相同，未追查既有日志的根因。
