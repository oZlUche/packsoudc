# MOD-95 · 进度日志截断后的重复结算保护 · claude-4 认领

| 项 | 值 |
| --- | --- |
| 任务 | [MOD-95](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/发布/模块化核查与分批改造.md#m95) |
| 轮次 | r1 |
| 线程 | claude-4 |
| 会话标记 | c4-fbfa39d7 · 8cccac58 |
| 认领时间 | 2026-12-18 01:30 UTC |
| 基线 | `970720c8b8f7e6606deb72073b70361e63230dd8`（#1800，MOD-09） |
| 分支 | `collab/mod-95-progress-receipts-r1` → `collab/mod-09-progress-r1` |

## 写入范围

本记录与同级 `MOD-95-evidence/`；新增 `core/run/mod_95/`、`tests/**/test_mod_95_*`、`tools/mod_95_*` 及对应 UID。MOD-09 实现、进度与奖励原规则、存档、注册表、界面与双语只读；公共入口与正式接线交一线。

## 下一交件点

A1：为 Mod09Progress 的 commit_battle、settle 加独立持久化提交记录（存档、趟、事件类型、事件号 + 载荷与进度版本）；可见日志截到 512 后仍能认出已入账事件；沿用 settled_runs 与原奖励规则，战斗与整趟结算分开。核连续超过 512 笔后重发首笔、同号异参、旧版本回写、战后及整趟存读、写入失败重试；经验与奖励只入一次，关项期间不补发，旧档缺明细不推断可重复领取，拒因可核。

## 交件（2026-12-18）

代码与测试 `7a41d4636`；证据 [MOD-95-evidence/table.md](MOD-95-evidence/table.md)（`tools/mod_95_receipts.gd` 输出）。MOD-09 实现、进度与奖励原规则一行没改。

### A1（亲测：MOD-09 原进度账之上）

- 新键 `progress.receipts`（默认开，坏值只停本项）；MOD-09 七项进度开关原样交 `Mod09Config`；存档键 `mod95` = 开关 + 回执本
- 回执本 `Mod95Receipts`：键 = 存档@趟@类型@事件号，值 = 载荷签名、进度版本、写了什么；**不裁剪**，与原 512 条事件账并存
- 战斗 `commit_battle`：先查别的存档 → 已入账（同参 = 原回执 done，异参 = mismatch）→ 旧档底（legacy）→ 可选进度版本（stale_version）；再交原 `Mod09Progress.commit_battle`，经验写手只在 MOD-09 经验项开时调
- 整趟 `settle`：回执之外仍守原 settled_runs 与原事件账；写下实入的资金、价值、物品、洞察、图鉴、成就、解锁
- 连续 600 场后重发第 1 场 = done，三个写手都不再加；同号异参、旧版本回写、别的存档都拒，拒因写在回执里
- 70 趟后（settled_runs 只留 64）重发第 1 趟 = done，结算次数不变

### 对照（证据表 + 测试）

- 回执关 = 原 MOD-09：600 场后重发第 1 场照写一次（回放 / 统计 / 经验各 +1），同号异参、旧版本都照写；整趟结算因原事件账（512 条内）还记得 run1 而拒（ledger_seen）
- 关经验期间入账：经验写手不调，之后开经验重发 = done，不补发
- 旧档无 `mod95`：按旧事件账立底（每趟最大场次），旧号与不大于底的号、settled_runs 里的旧趟一律 legacy，不推断可再领；新号照常
- 写入失败回滚：读回存前档再交 = 写手计数、结算次数、回执本与第一次一样；没回滚就重交 = 原回执
- 两轮存读（战后、整趟后）一字不差；读回后重发仍认得

### 阻断调用点

- 原 `Mod09Progress.commit_battle` / `settle` 只认 512 条事件号与 settled_runs；本层在外面包一层（`Mod95Run.HOST_POINTS`），正式接线要宿主在这两处改调本层，并把 `mod95` 跟进度一起存

### 命令与结果

| 命令 | 结果 | 退出码 |
|---|---|---|
| `godot --headless --path . --script res://tests/run_tests.gd -- test_mod_95`（`7a41d4636`） | 通过 23 项 | 0 |
| 同上 `-- test_mod_09` | 通过 58 项 | 0 |
| `godot --headless --path . --script res://tools/mod_95_receipts.gd` | 开关 + 战斗 / 整趟开关对照 + 旧档迁入 | 0 |
| `WARN_PORT=6089 bash tools/warnings.sh` | 只有基线 `bake` 整除警告，本卡 0 | 3 |
| 字集核对 | 无缺字 | — |
| `SKIP_WARNINGS=1 bash tools/test.sh`（快速层） | 60605 项 / 441 套件通过；非预期 ERROR 只有基线 5 条子窗口独占 | 0 |

### 未覆盖 / 待验

- 正式实局、真人、实机、界面、双语；宿主正式改调与写盘；回执本长期增长（不裁剪）的存档体积

### 想请 Codex 定的四点

1. 回执关着时仍不写回执（关 = 完全原规则），开回来后关闭期间的事件只能靠原 512 条账认 —— 照这样？
2. 旧档立底按每趟已见最大场次，不大于它的号一律 legacy（宁可少领不可重领）—— 照这样？
3. 别的存档的回执在回执关时也拒（存档身份是硬条件）—— 照这样，还是关时完全放行？
4. 进度版本只在宿主传 `ver` 时核（不传不核）—— 照这样，还是必传？

### 余量

本卡交出后，main `9e6862a72` 发布表里 claude-4 待接 MOD-96 → MOD-99，共 **2**。下一张 MOD-96。
