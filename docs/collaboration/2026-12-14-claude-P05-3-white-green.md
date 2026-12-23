# 2026-12-14 · Claude · P05-3 白绿档提测（待验收）

分支 `claude/project-thread-3vgitf`，PR #1316，被测代码 `f2d0a134a`。P05-3 只放开白绿两档，蓝、紫、金三档关闭，等本档验收通过后再逐档放开。本文是阶段性的完整报告；各步的简报见文末索引。

## 范围与版本

- **规则文件。** `data/authoring/balance/craft_rules.json` version 1，按产物稀有度分档。
  - 白档（0）开，`gate: none`，配方：smith_shortsword。
  - 绿档（1）开，`gate: none`，配方：smith_cleaver、smith_leather_armor、smith_longsword、smith_magic_staff、smith_round_shield、smith_shortbow、smith_warhammer。
  - 蓝、紫、金档关，配方列表为空。
  - 新增配方默认不纳入。魔法杖仍需原专属科技 staffcraft。
  - 首测回收率上限 `economy.max_recovery` 0.9。
- **词条规则。** `affix_rules.json` version 1，`quality_mode: p05`。新品质只对标准制作清单里开放的配方生效（`Smithy._stamp_quality`），清单外仍记旧品质。
- **经济参数（本阶段改动）。**
  - 复合弓工钱 300 → 350。
  - 基地贵重品买价 ×1.12（`market.json valuable_price_mult`，向上取整）。
  - 局内金银与贵重品手续费 1.10 → 1.12（三套 `economy_rules` 的 `bullion_premium`，向上取整，不吃讨价折扣）。
- **开关与回退。**
  - 关闭新制作：把 craft_rules 某档 `on` 改成 false，标准制作入口即对该档拒绝，钱、尘、库存、次数、首制都不变（`test_p05_craft::run_entry_gate`）。
  - 关闭新品质：`quality_mode` 改回 `legacy`。已记新品质的件不会被重新解释（`test_p05_quality::run_forge_switch`，`d1_switch.tsv` 重解释 0 件）。
  - 原铁匠铺「补缺」那条路一直保留，读取与旧档不受影响。

## 对照项与证据

| 项 | 内容 | 证据 |
|---|---|---|
| 空仓（B4） | 空材料仓、已开科技、有钱有尘、从未首制、没有发现：八张白绿都能用尘做出来。扣的钱和尘与手算一致，产物进仓库，记新品质 0，没有词条，不记真料首制 | `test_p05_craft::run_empty_warehouse` |
| 零改变（B4） | 未开科技（魔法杖）、差一尘、差一钱、仓库满：报价给理由，提交被拒，钱、尘、仓库、提交次数、首制、图鉴都不变 | `run_zero_change` |
| 再出发（B4） | 尘制成品带进新的一局，定义和字段不变 | `run_depart` |
| 真料（B6） | 扣真料，记真料首制，新品质。绿装从普通池送一次初始词条（1 条，来源 real，合法）；白装没有槽，不送并说明 | `run_real`、`run_affix_live` |
| 混料（B6） | 真料有几件扣几件，缺的只用尘抵扣缺的部分；不算全真料，不送词条，不记首制 | `run_mixed` |
| 尘制不暗扣 | 仓库里有真料，选尘制也一件不动 | `run_dust_no_hidden` |
| 特殊门槛 | 魔法杖专属科技；名单外、档关闭、蓝及以上都提交不了，直接调铁匠铺也不行（#1319） | `run_zero_change`、`run_entry_gate` |
| 自动配料 | 锁住、收藏、珍贵或委托要交的、旧品质、带词条的都不自动用；同价排序稳定 | `run_auto_pick_holds` |
| 报价与提交 | 报价指纹过期不提交并刷新；连点；只读和写入失败整单撤回（含委托进度） | `run_quote_key`、`test_p05_smithy_ui` |
| 随机 | 只看提交次数：预览不推进，同一提交号出同一条 | `run_seed` |
| 旧路不变 | 没用真料打过的配方，旧的补缺路照旧拒绝用尘 | `run_old_path` |
| 存档 | 提交次数 0 时不写键，老档逐字节不变 | `run_save` |
| 闭环（B10） | 八张白绿各走「尘制→卖」「尘制→炼」「全真料→卖」「全真料→炼」，没有一圈只增不减 | `run_loops` |
| 全局价差（B10） | 3340 行，涉及 338 件、18 种买入渠道：错误 0，可重复超标 0，有限供给超上限 0；批量上界按精确比判 | `evidence/2026-12-14-p05-3b4/spread*.tsv`、`test_p05_spread` |
| 经济闭环（B10） | 固定（无限供给）最高 0.8955（复合弓），判满足；散货有限路线 4 组按整批列出，都净亏，回收率 90.11%～96.77%，判有限超标 | `evidence/2026-12-14-p05-3b4/loops.tsv`、`loose_supply.tsv`、`test_p05_economy`、`test_p05_loose` |
| 品质开关（D1） | 35 张配方对照：开放清单内 8 张失去旧品质收益，清单外 0 张；切回不重解释 | `evidence/2026-12-14-p05-3c2/d1_switch.tsv` |
| 界面 | 做法键（补缺 / 尘制 / 真料 / 混料）、说明、报价；中英文三档字号截图，以及成功提交截图 | `evidence/2026-12-14-p05-3-ui/` |

B1～B3（存档、词条来源、品质拆分）在 P05-0～P05-2 已交，这次全量一起回归。B5（蓝紫金门槛）、B7～B9（刷新、附加、转移、中断）属于 P05-4～P05-6，本档不涉及。B11、B12 在 P05-7 整体提测时做。

## 回归

GODOT 4.7.1 stable a13da4feb，隔离 XDG 与 TMPDIR。

| 命令 | 结果 |
|---|---|
| `bash tools/test.sh --full`（`f2d0a134a`） | 通过 61281 项断言，446 个套件，退出 0；脚本错误 0，非预期 ERROR 0；跳过 0，覆盖缺口 0；耗时约 1076 秒 |
| `bash tools/warnings.sh` | 共 0 条 |
| `tools/import_content.gd` | 导入成功，1234 份资产，39 条警告 |

**全量。** 摘要见 `evidence/2026-12-14-p05-3-white-green/full.txt`。退出时仍有 RID、ObjectDB 实例和 5321 个资源残留，与 P04 验收时相同，不是这次引入的。

**逐方法对照 P04。** 工具 `tools/p05/method_diff.py`，比较对象是 P04 清单 `evidence/2026-12-14-p04-third/methods.tsv` 的 d69ef4011_full 列（437 套件 / 2011 方法）。结果见 `evidence/2026-12-14-p05-3-white-green/methods.tsv`。

- 删除 0。
- 相同 2009。
- 断言数变化 2：
  - `test_buff_editor::run_ui_text` 2506 → 2528，因为新增了界面文案键，它逐键检查。
  - `test_save_reliability_173::run_real_saves` 50 → 80，因为它逐个读 tests/fixtures/saves，P05-0 加了 8 个样本档。
- 新增 75 个方法，都在 9 个 test_p05 套件里：

| 套件 | 方法数 | 断言数 |
|---|---|---|
| test_p05_baseline | 8 | 137 |
| test_p05_sources | 6 | 183 |
| test_p05_quality | 8 | 82 |
| test_p05_ledger | 4 | 140 |
| test_p05_craft | 15 | 352 |
| test_p05_economy | 8 | 113 |
| test_p05_spread | 15 | 219 |
| test_p05_loose | 6 | 44 |
| test_p05_smithy_ui | 5 | 113 |

**首轮失败（保留）。** 在 `8c2caea77` 上第一次跑全量，446 个套件、61281 项断言中失败 5 条，都已在 `f2d0a134a` 修掉：

- 3 条在 `test_economy` 的「规则走管线」：P05-3b 第三轮（`10ec94464`）把 `bullion_premium` 手写在了导出器顺序之外，往返比对不一致。现已按导出器顺序放。这一项在第三轮的相关集里没跑到，以后的相关集加上 test_economy。
- 2 条在 `test_fonts_168`：新注释里用了字体子集外的 ⇔ 和 ρ，已改成中文。

首轮日志在 `evidence/2026-12-14-p05-3-white-green/full_first.txt`。

## 待统一验证（真人 / 实机）

按用户要求只列出，不写通过：

- 玩家能否看懂四个做法键的差别：补缺按原规则，尘制不扣真料，真料送词条。
- 实机鼠标点选做法键、连点提交。
- 大字号英文下砧面的拥挤程度。
- 新手对「尘制标准版没有词条、真料才送」这个取舍的理解。

## 简报索引

[P05-3a](2026-12-14-claude-P05-3a.md) · [P05-3b](2026-12-14-claude-P05-3b.md) · [P05-3b 第二轮](2026-12-14-claude-P05-3b2.md) · [P05-3b 第三轮](2026-12-14-claude-P05-3b3.md) · [P05-3b 第四轮](2026-12-14-claude-P05-3b4.md) · [P05-3c](2026-12-14-claude-P05-3c.md) · [P05-3c 第二轮](2026-12-14-claude-P05-3c2.md)

## 下一步

等 Codex 验收白绿档。通过后按 P05.md 逐档试开蓝档（门槛 discovered）。
