# MOD-79 · 跨章作物的移交许可与到期 · claude-4 认领

| 项 | 值 |
| --- | --- |
| 任务 | [MOD-79](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/发布/模块化核查与分批改造.md#m79) |
| 轮次 | r1 |
| 线程 | claude-4 |
| 会话标记 | c4-fbfa39d7 · 8443a34b |
| 认领时间 | 2026-12-18 00:43 UTC |
| 基线 | `2a36a6b379c83124bdd6b80ad8782e9bd01ee0e5`（#1868，MOD-36） |
| 分支 | `collab/mod-79-crop-carry-r1` → `collab/mod-36-soup-seed-r1` |

## 写入范围

本记录与同级 `MOD-79-evidence/`；新增 `core/run/mod_79/`、`tests/**/test_mod_79_*`、`tools/mod_79_*` 及对应 UID。L2-11 园丁演练、MOD-36 实现、一线 T35 题目 / 窗口 / 目录、存档、注册表、界面与双语总表只读；公共入口与正式接线交一线。

## 下一交件点

A1：06S2 新移交单独设键；用 hand_on_look 与 end_chapter 复核本章自然亲采、仍持有、可种、非末章，按章与实例提交一次；已成功的移交保留到原期限，关项不阻断无移交换章。核同种亲采与购买、放下后拾回、仅靠留籽计入、预览后出售、跨章旧请求；禁用后旧的带件请求不暗中换章；主动不携带仍可换章，已移交的同件不能连传，次章到期不续，不影响借地和接枝。

## 交件（2026-12-18）

- 可测提交：`db73cab36`（基线 MOD-36 `2a36a6b37`；之后只加本记录与证据）。提交：认领 `b6366e24d` → A1 核心与测试 `0d6db8170` → 工具 `db73cab36`
- 新增：`core/run/mod_79/` —— `Mod79Keys`（一键 `crop.hand_on` = 06S2 新移交；资格 = 本键开 + 持 06S2，不补牌）、`Mod79Config`（坏值只停本项 invalid、原演练不在 = absent、未知键留）、`Mod79Carry`（`look` 章末预览：带件先看本键，开 = 原 `hand_on_look`；不带件只看非末章；`end` 按「章 @ 日志条数」页面戳与请求号提交一次，旧页 stale、带件而关 = 拒且不换章，开 = 原 `end_chapter` 再按原规则复核；`carried` 当前移交的计入 / 到期）、`Mod79Run`（原演练 + `mod79` 一键 + `HOST_POINTS`）；测试 `tests/run/test_mod_79_carry.gd`（35 项）；工具 `tools/mod_79_carry.gd`；证据 [table.md](MOD-79-evidence/table.md)
- L2-11 演练、MOD-36 实现一行没改；没写一线 T35 题目、窗口或目录

### A1（亲测：持 06S2 + 06P2，第 1 章搜 n2、n3，买 m1 黑豆）

| 候选 | 原服务 | 开 | 关 / 坏值 |
|---|---|---|---|
| 亲采黑豆 | 能 | 换章，记 s2 {uid 4, from 1} | 拒 disabled / invalid，不换章，记录一字不变 |
| 同种购买黑豆、自带黑豆 | not_this | 拒 not_this | 拒（本键原因在前） |
| 放下又拾回同一件 | 能 | 换章 | 拒 |
| 只靠留籽计入的蜜瓜（已吃） | gone | 拒 gone | 拒 |
| 预览后出售 | 能 | 旧页 stale；新页 gone，不换章 | 拒 |
| 不带件 | — | 换章 | 换章（不记移交、不用牌） |

- 跨章旧请求：stale，不再换章、不记移交；没持 06S2：not_held

### 交成之后

- 第 2 章：黑豆计入（百草囊 1 种）；本章关掉本键也照算（不撤回），只是不能新交；同一件再交 again（提交同样拒，不换章）
- 第 3 章（关着不带件换章）：到期，不再计入；末章不能换章（last_chapter）

### 借地、接枝

- 关本键：06S3 借地（买 m1 黑豆）照常，记录与开着一致；06S4 接枝照常；不带件换章照常

### 确认、存读

- 连按同号回第一次，只换一次章；没有请求号拒
- 两次 JSON 往返：开关、演练记录、移交一致；读回后同号仍回第一次、不再换章；旧档无 mod79 = 开

### 阻断调用点

- 原 end_chapter / hand_on_look 没有新移交的开关：章末确认走 `Mod79Carry.end`，带件而关时拒，不会变成不带件换章（`Mod79Carry.BLOCKED`、`Mod79Run.HOST_POINTS`）

### 命令与结果

| 命令 | 结果 | 退出码 |
|---|---|---|
| `godot --headless --path . --script res://tests/run_tests.gd -- test_mod_79`（`db73cab36`） | 通过 35 项 | 0 |
| 同上 `-- test_p07_gardener` | 通过 2086 项、3 个套件 | 0 |
| `godot --headless --path . --script res://tools/mod_79_carry.gd` | 七种候选 × 三种开关 + 交成后第 2、3 章 | 0 |
| `WARN_PORT=6080 bash tools/warnings.sh` | 只有基线 3 条 `bake.gd`，本卡 0 | 3 |
| 字集核对 | 无缺字 | — |
| `SKIP_WARNINGS=1 bash tools/test.sh`（快速层） | 63204 项 / 448 套件通过；非预期 ERROR 只有基线 5 条子窗口独占 | 1 |

### 未覆盖 / 待验

- 正式实局、真人、实机、界面、双语；章末接线归一线；演练 replay（acts 里的 end）照原服务重放，不知道本键

### 想请 Codex 定的四点

1. 关着时带件请求的原因先报本键（disabled），不再报原规则原因（not_this 等）—— 照这样？
2. 已交成的移交在下一章关掉本键也照算到原期限 —— 照这样？
3. 页面戳 = 章 @ 演练日志条数：预览之后任何动作（出售、放下、进食）都让旧页 stale —— 照这样？
4. 不带件换章不看本键、不需要持 06S2 —— 照这样？

### 余量

本卡交出后，已发布、可按序接续的是 MOD-82（main c006ffa3e 发布表），待接 **1**（少于 3，请补单）。下一张 MOD-82。
