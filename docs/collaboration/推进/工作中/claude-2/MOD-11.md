# MOD-11 · 工坊回退适配（claude-2 认领）

- 卡：[MOD-11](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/发布/模块化核查与分批改造.md#m11)，r1
- 线：claude-2
- 会话标记：`a57e98a5d306`
- 认领时间：2026-12-17T13:52Z
- 基线：`360af4397061248e45660883a678f94f9da805f8`（P05 候选快照）
- 只读比对基线：已在同一 SHA 新建 `collab/mod-p05-snapshot-r1`（认领前远端无此分支，回读一致）。本卡与 MOD-13 草稿都指向它，绝不写回原修复线。
- 分支：`collab/mod-11-workshop-r1`，草稿 PR 回 `collab/mod-p05-snapshot-r1`，候选，勿合并
- 目标：
  - A1：按付费加工锁位裁决（main acceptance.md#item-views-08）核首次锁位与已有位。调用现成分档许可和 process_open，输出规则配置、开发覆盖、最终值与拒绝原因。缺字段、坏值、分档资格按原版解析，注入开不能绕过。保留普通锻造和已有加工成果。
  - A2：保留回退套件，逐关刷新、补槽、转移及各制作档。已付待选关后可结清一次，旧报价不能发起新加工。核尘、真料、锁位和原件守恒，交 MOD-13 已有与缺失入口清单。
- 写入范围：本记录、同级 `MOD-11-evidence/`、新增 `core/meta/mod_11/`、`tests/**/test_mod_11_*`、`tools/mod_11_*` 及对应 UID。只读既有服务，不写宿主、全局翻译、正式内容或他人分支，不改正式默认值。
- 交件点：A1 可测（开关解析 + 锁位资格 + 表）→ A2 可测（回退套件逐关对照 + 守恒 + 入口清单）。
- 余量：之后 T30 → T32（待接 2）。

## A1 可测

- `core/meta/mod_11/mod11_workshop_switches.gd`（Mod11WorkshopSwitches）：9 个键，分别是刷新、补槽、转移、首次锁位，以及标准制作 0～4 档。
  - `resolve(affix_rules, craft_rules, dev)` 每键输出规则配置值（直接调原版 `ItemAffixes.process_open` 与 `StandardCraft.tier_row` 解析，缺字段、坏值、缺档照原版）、配置来源、开发覆盖、最终值和原因。
  - 开发覆盖只能关不能开：注入「开」不绕过原配置；坏值忽略并记 `dev_bad`；未知键原样保留。规则层不读开发设置。
  - `rules_for(cfg, ...)` 把最终值写回规则表副本，交原有服务（报价、提交、标准制作）自己拦。原表不动，也不会打开原本关着的项。
- `core/meta/mod_11/mod11_workshop_rules.gd`（Mod11WorkshopRules）：
  - `refresh`：按付费加工锁位裁决（main acceptance.md#item-views-08 第 1 条）判断。刷新关闭、待选未结时不发起。已锁件只能原位刷新，不受首次锁位键影响。无锁件首次付费刷新要首次锁位键开。
  - `settle`：已付待选与任何开关无关，只结清一次。
  - `fill` / `transfer`：关闭或待选未结时拒绝。
  - `craft`：标准制作按产物稀有度那一档判断；原铁匠铺补缺料路线不受分档键影响。
  - `ENTRIES`：交 MOD-13 的已有与缺失入口清单。缺的主要是首次锁位在 `AffixRefresh.plan/submit` 里没有检查点，以及宿主读取开发覆盖的入口。
- 工具 `tools/mod_11_workshop.gd --table` → [a1-table.md](MOD-11-evidence/a1-table.md)：真实规则表与 4 组覆盖的解析表，加入口清单。
- 测试 `tests/run/test_mod_11_workshop.gd`：56 项通过（Godot 4.7.1 headless，退出码 0）。

### A1 问 Codex

1. 首次锁位在 P05 原版里没有任何配置，`workshop.first_lock` 的规则值恒为开，只能由开发覆盖关掉。这样可以吗？还是要在 affix_rules 里加字段（属于改正式内容，不在本卡范围）？
2. 开发覆盖按「只能关」处理：注入开不能打开原配置关着的项。对吗？
