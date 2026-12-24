# 云端游戏功能 02 · 局内交易预览

基线 main `8b1f77e39e3cdd18cb147f03a7f965ae13d93d16`，分支 `codex/cloud-shop-quote-02`。沿用[457 自动补差价](../457-shop-auto-settle.md)和 ShopSession 的左右盘货价、随身格、单件收购价及两只钱包。主 Codex 选择在放上桌按钮悬停时显示加入这一件后的整单付款方、应付额和缺口，保留按钮单价。预览假设摆放成功，未模拟棋盘找位，未改交易规则或拒收原因。

| 供应商及独立文件 | 秒 | 输入/输出 token | 估算美元 | 首次验收 |
|---|---:|---:|---:|---|
| [Sonnet 5.5](2026-12-21-cloud-shop-quote/claude.json) · [整单差额](../../../core/run/shop_quote.gd) | 3.044 | 232/309 | 0.003554 | 1/1，区分两方支付上限和两清，无副作用，返工 0 |
| [DeepSeek V4 Pro](2026-12-21-cloud-shop-quote/deepseek.json) · [双语提示](../../../ui/widgets/shop_quote_hint.gd) | 3.483 | 186/253 | 0.00124740 | 严格 0/1，分支和缺口文本正确，漏写指定基类，主 Codex 补一行，返工 1 次 |

多条件差额判断交 Sonnet，固定模板交 DeepSeek。两份均在文件范围内，主 Codex 审查后接入 shop_screen.gd，用户人工修改 0 分钟。官方模型列表可用，各一次请求正常停止，未重试。按 [LiteLLM 价格表](https://github.com/BerriAI/litellm/blob/main/model_prices_and_context_window.json) 每百万输入/输出 2/10、1.32/3.96 美元估算共 0.00480140 美元，以实际账单为准。

## 验证

Godot 4.7.1 隔离副本断网、清空环境，运行下列命令。对照组省略 shop_quote。

```bash
godot --headless --import
godot --headless --script res://tests/run_tests.gd -- shop_quote shop_barter_290 shop_keys item_actions_230
```

4 套件 307 项断言通过，新增 12 项覆盖双向余额不足、两清、零价、锁定和实际商店随身格抵扣。读取按钮提示后上桌，核对自动补差及钱包未提前扣款。未覆盖手动悬停视觉效果和全量游戏回归。没有预期负向报错。

接线前后相同三套件均 295 项通过，均有 shop_keys 锚点警告及退出时 51690 个 ObjectDB 实例、4193 个资源仍在使用的日志。加跑新套件后退出实例增至 56969，资源仍为 4193。额外开店用例的实例残留原因未定位，不能据此判定正常游戏发生泄漏。
