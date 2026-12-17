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

## A2 可测

- `core/meta/mod_11/mod11_workshop_host.gd`（Mod11WorkshopHost.new(flow, dev)）：先用 A1 规则按最终开关预查，过了再原样调真实 GameFlow 入口（`refresh_affix` / `choose_refresh` / `fill_affix` / `transfer_affix` / `standard_craft` / `forge`）。
  - 不换全局规则表。开发覆盖只会关，所以「预查 + 原服务」等同于「关过的规则表跑原服务」。
  - 拦下时什么都不动，返回 `mod11:<原因>`。没有服务时一律返回 `mod11:no_service`。
  - 已付待选的原样重交（同件、同槽、同一份报价）直通原服务，按已付处理，不重抽不重扣。结清不看任何开关。
  - `gates(uid, at)` 给面板和工具看各入口此刻的资格。
- 测试 `tests/run/test_mod_11_workshop_a2.gd`，55 项断言，6 组：
  - 默认无覆盖：宿主结果与原服务一致（补一条、转移、首次刷新扣 80 金并锁第 3 条）。
  - 逐个关刷新、补一条、转移：拿开着时的报价也拒，余额、计数、待选、仓库每件和磁盘都不动；其余两项照常；去掉覆盖后报价与关之前一样，同一份报价成交。
  - 首次锁位关：无锁件拒且不扣；已锁件换位拒；已锁件原位照常，扣刷新费 80 金 40 尘。
  - 开着付了一次刷新再关：原样重交不重扣；换槽、补一条、转移都拒；结清一次并落盘；再结清被原服务拒且什么都不动；重读后第 3 条是新条；结清后再刷新拒。
  - 关绿档：绿配方标准制作拒且什么都不动（制作次数 0）；白档照做；去掉覆盖后绿档照做；铁匠铺路线不看分档键。
  - 没有服务：六个入口都拒。
- 回退套件 `test_p05_rollback` 原样通过（30 项），与 A1 套件一起跑：3 个套件 141 项全过。
- 守恒：每个被拒的用例都对照了余额（金、尘）、刷新 / 补槽 / 转移计数、待选、仓库每件的 uid、页、位置、朝向、状态（含词条和锁位）和存档字节。转移的来源件不被消耗，标准制作不吃真料不扣尘。

### 交 MOD-13 的入口清单

| 入口 | 键 | 已有 | 缺 |
|---|---|---|---|
| 刷新报价 | workshop.refresh | AffixRefresh.plan（process_open） | 首次锁位：plan / submit 里没有检查点（本卡由宿主预查） |
| 刷新提交 | workshop.refresh | AffixRefresh.submit → plan（关、报价对不上、别的读档） | 同上 |
| 结清待选 | 无 | AffixRefresh.choose（关着也能结清） | — |
| 补一条报价 / 提交 | workshop.fill | AffixFill.plan / submit | — |
| 转移报价 / 提交 | workshop.transfer | AffixTransfer.plan / submit | — |
| 标准制作 | workshop.tier.N | StandardCraft.why_closed / plan / craft（tiers.N.on） | — |
| 铁匠铺补缺料 | 无 | Smithy.forge（不分档） | — |
| 开发覆盖读取 | 全部 | 本卡宿主收覆盖参数 | 正式宿主从开发设置读覆盖的入口 |
| 铁匠铺刷新 / 补一条 / 转移页签 | 全部 | 面板经 plan 的原因读 process_open | 铁匠铺刷新框（ui）没有首次锁位的拒绝说明文字 |

### A2 问 Codex

1. 被宿主拦下时，原因是内部码（`mod11:dev_off`、`mod11:pending`、`mod11:slot_change`），没有接玩家文字。接面板时用原服务现有的「暂未开放」（process.closed），还是首次锁位单独要一句？
2. 待选未结时，补一条和转移在宿主层就拒（`mod11:pending`）。原服务本身也拦，只是原因文字不同。保留宿主这一层，还是交原服务给原因？
3. 首次锁位关时，已锁件换位也报 `slot_change`（原服务同样拒）。这和 acceptance.md#item-views-08 第 1 条一致吗？

## 结果

- 全量（`tools/test.sh`，A2 提交 `50eed031b`，Godot 4.7.1 headless，独立 XDG 目录）：65091 项断言里失败 1 项，退出码 1。
  - 失败的是 `tests/test_layering.gd`「core 不认识 ui」：本卡入口清单的说明文字里写了界面类名。已改成文字描述。
  - 静态警告 2 条（本卡测试里一处三元写法 INCOMPATIBLE_TERNARY），已改。其余 0。
  - SCRIPT ERROR 0，非预期 ERROR 0。
- 修正后重跑 `test_mod_11_workshop`、`test_mod_11_workshop_a2`、`test_p05_rollback`、`test_layering`：全过。证据表已用工具重出。
- `tools/warnings.sh` 单跑时收集器没连上（换端口也一样），本次以全量自带的静态警告检查为准。
- 正式文件、存档格式、随机流与编号都没改；只新增本卡目录里的文件。
- 余量：接下来 T30 → T32（待接 2）。
