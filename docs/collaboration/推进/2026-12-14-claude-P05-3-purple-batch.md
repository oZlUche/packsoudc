# 2026-12-14 · Claude · P05-3 紫档同批：魔导杖、秘银附魔长剑（宝石必须实物）+ 全库校验

回 [P05-3-purple.md「同批开发 · 宝石与科技差异」「提测与放行」](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/P05-3-purple.md)，按 [验证方式](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/验证方式.md)（main `8dcb0dbf2`）。分支 `collab/p05-3-purple`，开发 PR [#1354](https://github.com/oZlUche/packsoudc/pull/1354)（→ `collab/p05-3-blue`）。接在第一批（溃烂之刃，[简报](2026-12-14-claude-P05-3-purple-1.md)）后面，被测代码 ``2aa382521`（配置、校验、用例）+ `62df4619e`（卷轴帧）`。金档、P05-4、P06-1 关着。

## 做了什么

1. **配置。** `craft_rules.json` 紫档名单 = `smith_festering_blade`、`smith_magus_staff`、`smith_mithril_sword`，门槛 extracted。`real_only` 加魔导杖、秘银长剑的宝石格（件数、最低品质读配方：魔导杖 2 颗 ≥ 稀有度 2，长剑 1 颗 ≥ 2）。金属格、秘银锭照原补缺规则。新增 `excluded`：钟摆刃写明「专属工艺」，材料锭、`forge_` 系列、档关着由规则自动推出，不用写。
2. **全库校验 `CraftCatalog.audit`**（`core/meta/craft_catalog.gd`），导入时代替原来单独的 `validate_real_only`：每档名单和实际配方双向差集；名单里的配方产物稀有度 = 这一档；不在任何名单、又说不出排除原因（excluded / 材料锭 / forge_ / 档关）的配方报错；跨档重复、未知门槛、空名单、real_only 写错、excluded 指向不存在的配方都报错。导入照旧：1234 份资产、39 条警告（与蓝档相同）。
3. 代码路径没有新分支：授权、报价、提交、直接调铁匠铺（standard）都走同一个 `why_closed` + `plan`（蓝档（二）的 real_only、第一批的 extracted 门槛），这一批只是配置 + 校验 + 用例。

## 验收条款 → 用例

| 条款 | 定义 | 规则组合 | 路线 / 种子 | 用例 | 旧证据 | 结论 |
|---|---|---|---|---|---|---|
| 名单正好三张，材料锭、钟摆刃、forge_ 不进 | 全库 | 名单 / 排除 | — | `test_p05_catalog.run_library`、`test_p05_purple_batch.run_library` | 第一批 run_rules | 自测通过 |
| 校验能抓错 | 全库 | 9 个隔离负例（漏列、多列、跨档、稀有度不对、未知门槛、real_only 错、excluded 错…） | — | `test_p05_catalog.run_negatives` | — | 每个负例单独报错 |
| 旧用例覆盖对照 | 全库 | — | — | `test_p05_catalog.run_old_coverage` | 白绿 / 蓝档用例 | 自测通过 |
| 授权：科技不足 / 达标分开，铺 2 / 3 级，没带出 / 带出 | 三张逐张 | 科技 ×（无 / 法杖工艺 3 / 秘银冶炼 1）× extracted | — | `run_authorize` | 第一批 run_rules | 自测通过 |
| 拒绝、报价、扣料、成品 | 三张逐张 | 纯尘 / 混料 / 全真料 × 有无 real_only | — | `run_dust`、`run_mixed`、`run_real`（期望全手算：点名按基础价，材料格取能顶格的最便宜一件，点名材料不顶格） | 白绿 run_real / run_mixed | 自测通过 |
| 魔导杖双宝石、同件争用、低品质、锁料 | 魔导杖 | real_only ×2 | — | `run_magus_gems` | 蓝档（二）run_rejects | 自测通过 |
| 秘银长剑单宝石 + 金属格混料，秘银锭不顶金属格 | 秘银长剑 | real_only ×1 + 尘补格 | — | `run_sword_mix` | — | 自测通过 |
| 回退：关档、规则写错不退回尘补，不抹记录 | 三张逐张 | — | — | `run_rollback` | 第一批 run_rules | 自测通过 |
| 旧报价零变化 | 三张逐张（GameFlow） | — | — | `run_quote_changed` | 第一批 run_guards | 自测通过 |
| 代表路线：同件带出 → 重载 → 制作 | 溃烂之刃 | 无科技、无 real_only | GameFlow 种子 271 | `test_p05_purple.run_route` | 第一批 | 第一批已交 |
| 代表路线：科技 + 宝石必须实物 | 魔导杖（代表秘银长剑同一组合） | 科技 + real_only | GameFlow 种子 125 | `run_routes` | — | 自测通过 |
| 程序驱动中英文锁定提示、解锁后报价 | 三张 | — | — | `frame_festering_lock_and_quote`、`frame_gem_lock_and_quote` | 第一批 UI | 自测通过 |
| 对照（仅发现、战败、托付、商店、卖出回购、寄存…） | 按机制共用 | — | — | 第一批 `run_certify` 13 例 | 第一批 | 不按配方重复 |

种子由 `tools/p05/purple_route_seeds.gd` 扫出（GameFlow 开局、构筑小样、标准套装、首个普通搜索点关遇敌搜三次、随身走到付得起的撤离点）：魔导杖 1..300 里 125 走通；秘银长剑 1..700 在这种走法下没翻出，它和魔导杖是同一种规则组合，按验证方式不重复走图，差别（金属格可尘补）在 `run_sword_mix`。

## 命令与结果

隔离 XDG 与 TMPDIR，Godot 4.7.1.stable.official.a13da4feb：

```sh
godot --headless --path . --script res://tools/import_content.gd                     # 导入成功：1234 份资产，39 条警告
godot --headless --path . --script res://tests/run_tests.gd -- /test_p05_purple_batch  # 176 项，退出 0
godot --headless --path . --script res://tests/run_tests.gd -- /test_p05_catalog       # 54 项，退出 0
godot --headless --path . --script res://tests/run_tests.gd -- /test_p05_purple        # 含 UI，320 项（3 个套件），退出 0
bash tools/warnings.sh                                                                 # 共 0 条
GODOT=/usr/local/bin/godot bash tools/test.sh --full                                  # 在 2aa382521 上：通过 62199 项断言，455 个套件，非预期 ERROR 0，EXIT=0（卷轴帧之后只重跑 test_p05_purple）
```

改动的旧断言：`test_p05_purple.run_rules` 名单改成三张；`test_p05_blue_gem.run_config` 里「别的宝石配方没声明」从魔导杖换成大法师杖（魔导杖这批声明了）。

证据：`docs/reports/testing/evidence/2026-12-14-p05-3-purple-batch/`（全量摘要、魔导杖实走种子表）。

## 未覆盖 / 待统一验证

- 实卖、实炼魔导杖 / 秘银长剑分资源核对：没有单独走（价格、尘值、工钱本批没改，EconomyCheck / SpreadCheck 的全量配方导入时照旧通过）；按 QA-Blue-Gem 的做法留给排查线复核。
- 真人在铁匠铺看锁定原因、放宝石后报价：待统一验证。
