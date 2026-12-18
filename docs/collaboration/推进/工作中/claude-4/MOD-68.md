# MOD-68 · 鉴定后放弃初选与另看一件 · claude-4 认领

| 项 | 值 |
| --- | --- |
| 任务 | [MOD-68](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/发布/模块化核查与分批改造.md#m68) |
| 轮次 | r1 |
| 线程 | claude-4 |
| 会话标记 | c4-fbfa39d7 · cafad53f |
| 认领时间 | 2026-12-18 00:10 UTC |
| 基线 | `dc6654c2aa67eb23fca0b01cf45e11bbd4ddd81f`（#1774，T31） |
| 分支 | `collab/mod-68-appraise-redraw-r1` → `collab/p07-t31-redraw-trial-r1` |
| 临时配测 | MOD-22 [#1857](https://github.com/oZlUche/packsoudc/pull/1857)，只在临时副本取件，不合分支 |

## 写入范围

本记录与同级 `MOD-68-evidence/`；新增 `core/run/mod_68/`、`tests/**/test_mod_68_*`、`tools/mod_68_*` 及对应 UID。T31 样例、L2-12 鉴定服务、MOD-22 / MOD-64 实现、存档、注册表、界面与双语总表只读；公共入口与正式接线交一线。

## 下一交件点

A1：沿用 MOD-22，单独控制 08S3 的新换件请求；未持不能强开，关闭换件不阻断普通鉴定或结束拒绝；已揭晓结果只在原件原槽采用或保留一次，另看属于新操作。同名 A、B、C：A 零槽揭晓后放弃，另看 C 并选定；对照仅保留 A、两次放弃、非法槽与旧回调；在首次揭晓、放弃后、C 已揭晓三处关项并读回；核次数、抽取流、原词条与实例，不退次、不静默换件、不重抽。不重复 MOD-64 的搜索与装备。

## 交件（2026-12-18）

- 可测提交：`7f031eab5`（基线 T31 `dc6654c2a`；之后只加本记录与证据）。提交：认领 `d9509cc41` → A1 核心与测试 `05be7d9be` → 工具与警告清零 `7f031eab5`
- 新增：`core/run/mod_68/` —— `Mod68Keys`（一键 `appraiser.redraw` = 08S3 放弃后另看一件；MOD-22 两键按路径交给它，不在 = 原演练，原因 `mod68:mod22_absent`；只用现有 L2-12 牌号）、`Mod68Config`（坏值只停本项 invalid、原演练不在 = absent、未知键留；MOD-22 键原样交它解析）、`Mod68Redraw`（`page` 只读：状态、已用、当前揭晓、可另看的件与各自原因；`go` 一次确认：appraise / take / other / end，MOD-22 在时新鉴定、采用、结束都经它的闸；另看先查本键，再查 MOD-22 鉴定总键，最后原演练；请求号去重、页面戳 = 章 @ 动作数）、`Mod68Run`（存读 + `HOST_POINTS`）；测试 `tests/run/test_mod_68_redraw.gd`（单独 34 项，配 MOD-22 36 项）；工具 `tools/mod_68_redraw.gd`；证据 [table.md](MOD-68-evidence/table.md)（单独）、[table-with-mod22.md](MOD-68-evidence/table-with-mod22.md)（临时副本配 MOD-22 `71981b93b`）
- T31 样例、L2-12 鉴定服务、MOD-22 / MOD-64 实现一行没改；配套只在临时副本 `checkout 71981b93b -- core/run/mod_22 tests/run/test_mod_22_appraiser.gd*`，未提交

### A1（亲测，全开，main 样例）

| 步骤 | 结果 | 状态 | 已用 / 剩余 | A 零槽 | C 零槽 |
|---|---|---|---|---|---|
| 鉴定 A 零槽 | 揭晓一条 | shown | 1 / 3 | 原样 | 原样 |
| 放弃（保留原词条） | 拒绝开着，可另看 B[0,1]、C[0]，不含 A | refused | 1 / 3 | 原样 | 原样 |
| 另看 C 零槽 | 揭晓在 C 零槽 | shown | 1 / 3 | 原样 | 原样 |
| 采用 | 写入 C 零槽一次 | done | 1 / 3 | 原样 | 新词条 |

- 与原演练同一路线逐项相同（词条、次数、抽取流）；另看不再扣次数、不退次、不重抽 A
- 对照：只保留 A（结束）、两次放弃（第二次放弃即结束）、非法槽、同件 A、旧回调 stale、连按回首次回执；未持 08S3（no_s3）放弃即结束，另看 not_refused；alone（B、C 已加工）另看 processed

### 关换件的三处（各自读回两次）

- 首次揭晓后关：揭晓结果原样不重抽；放弃照常，拒绝开着，但页面另看全不可选（disabled），确认另看同一原因拒绝、不抽不写；结束拒绝照常
- 放弃后关：另看拒绝，状态与词条不变；再开后另看 C，抽到的和一直开着相同（抽取流没被消耗）
- C 已揭晓后关：仍在 C 零槽采用一次，再采用 not_shown
- 关换件不挡普通鉴定；坏值 = invalid 只停本项；旧档无 `mod68` = 全开

### 接 MOD-22（临时副本）

- 鉴定总键关：新鉴定 `mod22:appraise_off`；放弃后另看也拒同一原因，不写
- MOD-22 不在：鉴定照原演练，写了的 MOD-22 键记为待接

### 阻断调用点

- 原演练放弃后另看没有单独的开关检查点：鉴定页另看列表调 `Mod68Redraw.page`，确认发 `Mod68Redraw.go`（`Mod68Redraw.BLOCKED`、`Mod68Run.HOST_POINTS`）

### 命令与结果

| 命令 | 结果 | 退出码 |
|---|---|---|
| `godot --headless --path . --script res://tests/run_tests.gd -- test_mod_68`（`7f031eab5`） | 通过 34 项 | 0 |
| 同上，临时副本配 MOD-22 `-- test_mod_` | 通过 120 项（MOD-68 36 + MOD-22 84） | 0 |
| 同上 `-- test_p07_trial_redraw` | 通过 373 项、2 个套件 | 0 |
| `godot --headless --path . --script res://tools/mod_68_redraw.gd`（单独 / 临时副本） | 四种开关 × 四个样例 × 四条路线 + 中途关与读回 | 0 / 0 |
| `WARN_PORT=6069 bash tools/warnings.sh` | 只有基线 3 条 `bake.gd`，本卡 0 | 3 |
| 字集核对 | 无缺字 | — |
| `SKIP_WARNINGS=1 bash tools/test.sh`（快速层） | 62861 项 / 447 套件通过；非预期 ERROR 只有基线 5 条子窗口独占 | 1 |

### 未覆盖 / 待验

- 正式实局、真人、实机、界面、双语；鉴定页宿主接线归一线；不重复 MOD-64 的搜索与装备

### 想请 Codex 定的四点

1. 首次揭晓后关换件：放弃仍可用（拒绝开着，只是不能另看），而不是连放弃一起停 —— 照这样？
2. 拒绝开着且换件关闭时，结束拒绝照常可按 —— 照这样？
3. MOD-22 鉴定总键关时，另看也算「新鉴定」一并拒绝（`mod22:appraise_off`）—— 照这样？
4. C 已揭晓后关换件：仍允许在 C 零槽采用或保留一次（已揭晓的结果不作废）—— 照这样？

### 余量

本卡交出后，已发布、可按序接续的是 MOD-72 → 76（main 600b1d93c 发布表），待接 **2**。下一张 MOD-72。
