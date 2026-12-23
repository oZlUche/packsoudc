# P05-3 白绿档复验 · 整摞成交与宝石化

2026-12-14 · Codex · [验收标准](../../collaboration/P05.md) · [上轮报告](2026-12-14-p05-3-white-green-review.md) · [Claude 简报](https://github.com/oZlUche/packsoudc/blob/4ed54f2ff/docs/collaboration/2026-12-14-claude-P05-3-stack.md) · [开发 PR #1316](https://github.com/oZlUche/packsoudc/pull/1316)

**整摞成交与回购通过。B10 仍需返修，暂不开蓝档。** 复验 `1576bdcf8deb60ba6d6802c3c94c4251c5346878`，上版 `f2d0a134a815e2634dfef6d83819381737c1a14e`。开发头 `4ed54f2ff` 后补简报、开发记录与测试清单，未再改代码。检查了单件估价、交易会话、宝石化、价差扫描及测试增量。下述结果均为独立执行。

## 已修复

[交易和磁盘读回明细](evidence/2026-12-14-p05-3-stack-review/trade.tsv)。重跑上轮种子 71 与商店种子 11，三套规则 standard、prologue、slice_ruins 各测 4 组。单枚和 11 枚为构造对照，5 枚由致密玄武岩实际压缩，提炼走 on_pick。商人初始 160，玩家 500。

| 大地结晶 | 上版到账 | 本版报价、实收及原单回购 | 离店读回后实扣 | 卖后再买净额 |
|---|---:|---:|---:|---:|
| 单枚 | 1 | 1 | 6 | −5 |
| 压缩 5 枚 | 1 | 9 | 30 | −21 |
| 提炼 5 枚 | 1 | 10 | 35 | −25 |
| 11 枚 | 1 | 19 | 66 | −47 |

- 核 ShopScreen 出售、拿回按钮金额与天平，实际调用 deal，双方账差守恒，同会话撤销恢复 UID、状态与钱包。再次出售后离店，把商店节点内容放进测试地图，经 RunSave.write/read 落盘读回，重开商店再付款。离店再来沿用测试钱包，另验货物编号、数量与价值。未实走地图往返。
- 原“11 件等于 1 件”断言已替换，局内上界与离店买回渠道已纳入。独立运行 tools/p05 下 spread_check、economy_check、bullion_premium、shop_stack_trades、loose_supply（5000 局），均退出 0，七表与提测证据逐字节相同。价差汇总 8614 行，最高 89.29%，固定供给闭环最高 89.55%。有限散货继续单列。扫描以定义为主，不能证明多种实例效果叠加后的金额正确。

## B10 返修

[三套规则两版共 30 笔局内交易](evidence/2026-12-14-p05-3-stack-review/order.tsv) · [仓库成交与跨版读档](evidence/2026-12-14-p05-3-stack-review/warehouse.tsv)

固定大地测试场景 71，棋盘保留包，只放一个候选，确认宝石化实际命中。用 on_pick 触发宝石化及提炼，破损由 spend_charge 耗尽并调用 WearModule.shatter。商店节点种子 11、倍率 1，取玩家和商人实际账差。另将同条件物品置于空仓，MetaSave 写入再读回，按 sell_item 实收及仓库移除核对。使用可控状态，未模拟自然抽卡、逐场磨损或撤离过程。

| 操作顺序 | 上版局内 | 本版局内 | 上版基地 | 本版基地 |
|---|---:|---:|---:|---:|
| 火焰魔晶石，仅破损 | 17 | 17 | 51 | 51 |
| 先破损再宝石化 | 17 | **5** | 102 | 102 |
| 先宝石化再破损 | 17 | **34** | 640 | 640 |
| 5 枚大地结晶，先提炼再宝石化 | 1 | 21 | 300 | 60 |
| 同数量，先宝石化再提炼 | 1 | 10 | 30 | 30 |

1. **破损折损重复或遗漏。** 火焰魔晶石原值 320，破损系数 0.16。[宝石化](https://github.com/oZlUche/packsoudc/blob/1576bdcf8/core/run/faith/perks/earth_heaven_perk.gd#L493)把已折损的 51 翻成 102，[局内出售](https://github.com/oZlUche/packsoudc/blob/1576bdcf8/core/run/shop_session.gd#L130-L145)再次打折，增值后反从 17 降到 5。反向顺序写入 640，[基地估值](https://github.com/oZlUche/packsoudc/blob/1576bdcf8/core/inventory/item_value.gd#L56-L65)遇实例值直接返回，遗漏破损。局内顺序差是本轮新出现，基地顺序差在上版已存在。
2. **提炼抹掉宝石化增值。** [重写结晶单价](https://github.com/oZlUche/packsoudc/blob/1576bdcf8/core/run/faith/perks/earth_heaven_perk.gd#L789-L806)只保留定义值和提炼。先宝石化一次、两次再提炼，重量分别为 20、40，基地均只得 30，与仅提炼的重量 10、售价 30 对照。上版已有覆盖问题。先提炼再宝石化的平方放大在新建物品上已修复。
3. **旧档边界。** 上版写出的七份样本由本版读入均成功。先提炼再宝石化的旧 5 枚仍记单价 60，基地实售 300，本版局内估价 102，新造对应为 60、21。旧档这列局内仅估价。保留旧档既有权益，禁止仅按件数猜测并全量改写历史值。列明可识别与不可识别旧状态的处理及再加工结果。

### 给 Claude 的复验条件

- 区分未折损单价、永久价值倍率、提炼加值与破损状态，保持同物同状态同条件同价。按当前单件渠道规则，火焰魔晶石两个顺序都应只折损一次，局内 34、基地 102。保持普通未宝石化的破损基线。提炼按基础单价加成后叠加已有宝石化倍率，和重量保持一致。勿按来源分价。
- 补有、无宝石化及多次叠加、两种顺序、存读、压缩、基地实售、局内出售与离店买回的交叉用例，独立计算预期并核账。验证旧值不被重复放大或无依据缩水。提交新 SHA、明细、价差扫描与完整回归。无需改白绿配方或推进蓝档。

## 验收边界与运行记录

| 项目 | 结论 |
|---|---|
| B1 | 存档套件及七份跨版仓库样本已测，旧异常值的后续处理待补 |
| B2 | 词条来源及配置回归，本轮未重做双导入 |
| B3 | 品质套件回归，宝石化计价问题归 B10 |
| B4 | 八配方和出发回归，沿用上轮逐件出发证据 |
| B5 | 蓝紫金保持关闭，各档门槛未验 |
| B6 | 白绿纯尘、真料、混料回归，跨档未验 |
| B7 | 刷新留旧待后续 |
| B8 | 附加与转移待后续 |
| B9 | 制作失败回滚回归，完整中断矩阵未验 |
| B10 | 整摞及回购通过，组合估价需返修 |
| B11 | P04 留空路线及商店自动图形回归，后续加工再战未验 |
| B12 | 通过。修正筛选后各组退出 0，无跳过或覆盖缺口 |

Godot 4.7.1.stable.official.a13da4feb，隔离 HOME、XDG 与 TMPDIR，各组覆盖重叠。命令如下。

```sh
bash tools/test.sh --focus test_p05
bash tools/test.sh --related test_p02 test_p03 test_p04 test_p05 test_quality_279 test_smithy_251 test_smith_counts_310 test_recipe_techs_252 test_alchemy_354 test_base_market_251 test_market_qty_buy test_warehouse_163 test_tech test_shop test_bullion test_fonts_168 test_economy test_characters_256 test_game_flow test_god_cards_388 test_god_earth test_crystal_148
bash tools/test.sh --full
```

| 范围 | 套件 | 方法 | 通过断言 | 退出码 |
|---|---:|---:|---:|---:|
| P05 | 10 | 82 | 1573 | 0 |
| 相邻含 P05 | 50 | 326 | 6327 | 0 |
| 全量 | 447 | 2093 | 61471 | 0 |

相邻首轮误用未命中筛选词 test_ransom，5693 项零失败但有 1 个缺口，退出 1，未计为通过。改用含 run_ransom 的 test_characters_256，并覆盖流程、信仰和耐久后重跑。全量逐方法与[开发清单](https://github.com/oZlUche/packsoudc/blob/4ed54f2ff/docs/reports/testing/evidence/2026-12-14-p05-3-stack/methods.tsv)一致。对照上版 2086 个方法无删除，新增 7 个方法共 183 项，run_quantity_bound 由 24 增至 31。

全量摘要 882428 ms，加载 1377 个脚本，38 种内容一致，静态警告、脚本错误及未解释 ERROR 均为 0。空池、非法配置及坏档属负例。两版各有 16 行 Unicode 解析提示，退出时仍有 RID、ObjectDB 和 5321 个资源残留。

Xvfb、Mesa llvmpipe、OpenGL 3 下两版分别运行 test_shop_tent_233、test_item_actions_230、test_quick_right_click_300、test_bare_text_batch3。均 4 套件 148 项，跳过及缺口 0，退出 0。两版结束摘要后都出现纹理、RID、ObjectDB、RenderingServer 析构及 5758 个资源残留，按退出清理问题单列。真人鼠标拖放、数字可读性与实机验证未测，统一后置。
