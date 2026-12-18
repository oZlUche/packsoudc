# MOD-82 · 返程发现的类别偏好 · claude-4 认领

| 项 | 值 |
| --- | --- |
| 任务 | [MOD-82](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/发布/模块化核查与分批改造.md#m82) |
| 轮次 | r1 |
| 线程 | claude-4 |
| 会话标记 | c4-fbfa39d7 · 7f678fd0 |
| 认领时间 | 2026-12-18 00:52 UTC |
| 基线 | `180e5f001bd527be15919b8cdb6d63df8453408d`（#1928，MOD-69） |
| 分支 | `collab/mod-82-return-preference-r1` → `collab/mod-69-return-gate-r1` |

## 写入范围

本记录与同级 `MOD-82-evidence/`；新增 `core/run/mod_82/`、`tests/**/test_mod_82_*`、`tools/mod_82_*` 及对应 UID。返程原服务、MOD-69 实现、真实持牌、判定流、存档、注册表、界面与双语总表只读；公共入口与正式接线交一线。

## 下一交件点

A1：07P1 类别偏好与返程发现分开；背包确认原有偏好类别，按本次有效持牌给 class_weights 与 draw_batch 传参，在真实命中路径核对抽取；关只去掉偏好倍率，保留已选值与既有批次；不改真实持牌、不替换判定流。同种子核未持、持有单关、偏好类空池与多类池，合法类权重 ×2、品质权重不变；对照初判、再试、遭遇暂存、恢复后下一批；看偏好不消耗随机数，关发现仍能行走，不引起额外命中或兑换。

## 交件（2026-12-18）

代码与测试 `17e5ec084` 之后的提交（改名修静态警告 + 工具）；证据 [MOD-82-evidence/table.md](MOD-82-evidence/table.md)。

### A1（亲测：L2-08 演练 LOOP 图，MOD-69 之上，持 07P1 选食材）

- 新键 `return.prefer`（07P1，默认开，依赖 MOD-19、MOD-69；存档键 `mod82` 只存开关，已选类别由演练自己保存）
- 背包确认看 `Mod82Pref.look`：开 → 偏好类权重 ×2（食材 25 → 50），其余类和品质权重 85 / 15 不变；关 → 原因 `disabled`，四类回原权重，已选值保留；未持 → `not_held`
- 偏好类空池（食材没有可抽件）：表里该类不出，其余照旧，不报错
- 看偏好不消耗随机数（看前看后同种子结果一致）

### 真实命中路径

- 每次行走走 `Mod82Pref.step`（里面是 MOD-69 `Mod69Gate.step`），07S2 再试走 `Mod82Pref.again`；每批发现与 `R.draw_batch(pool, R.stream(seed, ch, node, "batch"), 有效偏好)` 逐件核对，表里都是「是」
- 同种子初判：开 = barbarian_necklace + wolf_shank；关、未持 = bandage + pine_resin（关和未持一致）
- 07S2 再试、遭遇暂存、读回后下一批：三种开关命中数、批次数都一样，不多命中、不多兑换
- 关发现（`return.judge`）：仍能行走，命中 0、批次 0，有效偏好照旧显示

### 存读

- JSON 往返后开关、已选值、下一批一致；旧档无 `mod82` = 开

### 阻断调用点

- 原演练 `_hit` 直接取 07P1 行的 prefer，没有开关入口：本卡在一次调用里临时把该行 prefer 置空、调用一结束原样放回（`Mod82Pref.BLOCKED`、`Mod82Run.HOST_POINTS`），正式接线要一个偏好闸门

### 命令与结果

| 命令 | 结果 | 退出码 |
|---|---|---|
| `godot --headless --path . --script res://tests/run_tests.gd -- mod_82` | 通过 24 项 | 0 |
| 同上 `-- test_mod_69` / `-- test_mod_19` / `-- test_p07_scavenger_return` | 通过 26 / 52 / 1028 项 | 0 |
| `godot --headless --path . --script res://tools/mod_82_prefer.gd` | 权重表 + 同种子命中表 + 关发现 | 0 |
| `WARN_PORT=6083 bash tools/warnings.sh` | 只有基线 3 条 `bake.gd`，本卡 0（先报的 `call` 参数遮蔽已改名） | 3 |
| 字集核对 | 无缺字 | — |
| `SKIP_WARNINGS=1 bash tools/test.sh`（快速层） | 61768 项 / 447 套件通过；非预期 ERROR 只有基线 5 条子窗口独占 | 1 |

### 未覆盖 / 待验

- 正式实局、真人、实机、界面、双语；偏好闸门接线归一线

### 想请 Codex 定的四点

1. 关闭时靠「一次调用内临时置空 07P1 行的 prefer、结束放回」实现，不碰持牌和槽位 —— 可以作为接线前的过渡？
2. 关只去掉倍率，已选类别保留，重新打开后直接按原选值生效、不用重选 —— 照这样？
3. 关发现（`return.judge`）时看页仍显示有效偏好（只是不抽）—— 照这样，还是应显示「未生效」？
4. 07S2 再试、遭遇暂存后的批次按抽取当时的开关算，不按初判时的开关锁定 —— 照这样？

### 余量

本卡交出后，main `01ddbad03` 发布表里 claude-4 待接 MOD-83 → MOD-84 → MOD-88，共 **3**。下一张 MOD-83。
