# P05-3 白绿档复验 · 宝石化组合估价

2026-12-14 · Codex · [任务](../../collaboration/P05.md) · [Claude 简报](https://github.com/oZlUche/packsoudc/blob/59b526cad/docs/collaboration/2026-12-14-claude-P05-3-combo.md) · [上轮反馈](2026-12-14-p05-3-stack-review.md) · [开发 PR #1316](https://github.com/oZlUche/packsoudc/pull/1316)

**白绿档通过，继续 P05-3 蓝档。** 实测 `59b526cad92e5d24395e57738db7977749f25201`，含功能提交 `68384ac63` 和最后将测试改用 spend_charge 的修订。核对了 ItemValue、实例读档、堆叠、宝石化与提炼、商店计价的差异。未改游戏代码。

## B10 返修结果

[实际交易](evidence/2026-12-14-p05-3-combo-review/trade.tsv) · [基地成交和旧档](evidence/2026-12-14-p05-3-combo-review/legacy.tsv)

| 新造样本 | 基地实收 | 局内实收 | 离店重开买回实扣 |
|---|---:|---:|---:|
| 火焰魔晶石仅破损 | 51 | 17 | 57 |
| 破损和宝石化，两种顺序 | 102 | 34 | 115 |
| 5 枚大地结晶提炼和宝石化，两种顺序 | 60 | 21 | 70 |

- 重用上轮独立探针。大地种子 71，保留包和一个候选，确认宝石化命中，提炼走 on_pick，耐久耗尽走 spend_charge 及 shatter。另组入仓经 MetaSave 保存重载再 sell_item，按实际资金差额核账。两次宝石化再提炼，5 枚基地实收 120。
- 商店节点种子 11、倍率 1，三套规则每套 5 种状态，核对双方账差、原单撤销及再次出售。离店后把节点内容放入测试地图，经 RunSave 写盘读回，再用原测试钱包实际购买。15 笔均按表成交，数量及价值稳定。另复跑上轮单枚、压缩、提炼及 11 枚对照共 12 笔，收款依次为 1、9、10、19。未模拟自然抽卡和地图往返。
- 用 f2d0a134a 生成的七份仓库样本做跨版验证。旧版先宝石化再破损漏折损的 640 更正为 102。无法可靠识别的旧整数保留原额，包括旧版放大的 300 及曾被覆盖的 30。连续两次写盘重载未再次改变，重新宝石化只应用一次。旧物仍可能与新造价不同，不据数量反推历史。
- 独立运行 tools/p05 下的 value_combo_table、shop_stack_trades、spread_check、economy_check，均退出 0，七张表与提交逐字节相同。价差 8614 行，最高 89.29%，固定闭环最高 89.55%。有限散货 96.77% 延续前次记录，不重复调价。

## 回归及范围

Godot 4.7.1.stable.official.a13da4feb，隔离 HOME、XDG 及 TMPDIR。以下各组有重叠。

```sh
bash tools/test.sh --focus test_p05
bash tools/test.sh --related test_p02 test_p03 test_p04 test_p05 test_quality_279 test_smithy_251 test_smith_counts_310 test_recipe_techs_252 test_alchemy_354 test_base_market_251 test_market_qty_buy test_warehouse_163 test_tech test_shop test_bullion test_fonts_168 test_economy test_characters_256 test_game_flow test_god_cards_388 test_god_earth test_crystal_148
bash tools/test.sh --full
```

| 范围 | 套件 | 方法 | 通过断言 | 退出码 |
|---|---:|---:|---:|---:|
| P05 | 11 | 87 | 1687 | 0 |
| 相邻含 P05 | 51 | 331 | 6441 | 0 |
| 全量 | 448 | 2098 | 61585 | 0 |

三组均无跳过或覆盖缺口。逐方法与提测清单相符。上版 2093 个方法计数不变，新增 5 个方法共 114 项。全量加载 1379 个脚本，38 种内容一致，静态警告、脚本错误及未解释 ERROR 为 0。空池、坏档、非法配置为预期负例，退出时仍有 RID、ObjectDB 和 5321 个资源残留。

Xvfb、Mesa llvmpipe 下复跑 test_shop_tent_233、test_item_actions_230、test_quick_right_click_300、test_bare_text_batch3，148 项通过，退出 0。图形退出时仍有纹理、RID、RenderingServer 析构及 5758 个资源残留，类别与上轮一致。

| 验收项 | 本次结论 |
|---|---|
| B1 | 存档套件及七份旧版磁盘样本通过，真实玩家旧档未测 |
| B2 | 来源、池及配置回归通过，双导入沿用白绿首验 |
| B3 | 品质回归通过，组合估价见 B10 |
| B4 | 八张白绿制作回归通过，逐件出发沿用首验 |
| B5 | 蓝紫金保持关闭，分档验收待做 |
| B6 | 白绿纯尘、真料、混料回归通过，跨档待做 |
| B7 | 刷新与留旧待做 |
| B8 | 附加与转移待做 |
| B9 | 制作失败回滚回归通过，加工中断矩阵待做 |
| B10 | 白绿返修通过，后续档位与加工闭环随功能验证 |
| B11 | P04 留空及商店自动图形回归通过，加工再战待做 |
| B12 | 本次定向、相邻、全量均通过 |

真人拖放、自然游玩顺序、实机可读性和玩家旧档体验统一后置，未计通过。本次只放行白绿档，未合并开发 PR。
