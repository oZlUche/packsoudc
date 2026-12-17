# MOD-09 · claude-3 工作记录

[任务卡](../../发布/模块化核查与分批改造.md#m09) · [接口与交付](../../发布/模块化核查与分批改造.md#接口与交付) · [共同交付要求](../../发布/功能开关与背包决策.md) · [接单流程](../../多线程接单方案.md)

## 认领

- 任务号与轮次：MOD-09 进度与辅助展示 · r1（三线，MOD-06 后）
- 线程号与会话标识：`claude-3`（接力线）· 会话随机标识 `15b8c3ec`
- 认领时间：2026-12-17T12:18:35Z
- 基线 SHA：`f0b27aa23a8df78ea3d05962687881dad507dcba`（main，第一、二批独立起点）
- 远端分支：`collab/mod-09-progress-r1`，草稿 PR 目标 `main`，候选勿合并
- 目标：普通经验与升级、图鉴、成就、统计日志、回放归档、行动预览、摆放试算分开；纯计算只读，进度侧按事件号生成增量；主线通关、教程权益、章节解锁和重复结算防护留在宿主；与信仰共用的等级事实保留只读接口，不暗开神明
- 允许写入范围：本文件与同级 `MOD-09-evidence/`（含 `.gdignore`）；新增 `core/run/mod_09/`（含 UID）、`tests/**/test_mod_09_*.gd`、`tools/mod_09_*`。不改宿主、全局翻译、正式内容、正式默认值或他人分支
- 交件点：A1 七项分开与事件号增量（替身 + 真实服务）；A2 同一次胜利、同一次撤离各重放两次的逐项对照，交 10 写点清单与对照结果

## 交件（A1 + A2）

- 可测提交 `105653463`（快速层跑在同一提交）。只新增 `core/run/mod_09/`（6 个脚本 + UID）与 `tests/run/test_mod_09_progress.gd`；**宿主、翻译、正式内容、正式默认值零改动**，没有界面改动（无截图）。

### 入口

```gdscript
var cfg := Mod09Config.from(raw)                     # 七键，默认开；非布尔沿用开（invalid）；未知键保留
var ledger := Mod09Ledger.new()                      # 事件号账：battle:<run_id>:<第几场> / settle:<run_id>，跟存档
Mod09Progress.commit_battle(ledger, cfg, run_id, i, {"replay": fn, "stats": fn})   # 同一事件号第二次什么都不写
Mod09Progress.settle(ledger, cfg, meta, result, achievements, chapter)            # absorb 照常；按开关还原图鉴 / 跳过成就
Mod09XpGate.install(run, cfg)                        # 关经验：战斗、走深不加普通经验，返回依赖等级事件而停的能力与原因
Mod09Assist.preview(run, path, cfg) / Mod09Assist.trial(run, cfg)   # 关了给 {"disabled": 原因} / null
```

### 键表（`Mod09Keys`）

| 键 | 侧 | 宿主服务 / 写点 | 事件 | 关闭后 |
|---|---|---|---|---|
| progress.xp | 进度 | `LevelModule.gain`（战斗 / 走深 / 祷告 / 事件）/ `modules.level` | 胜利、移动 | 不加普通经验 → 无新普通选牌；已欠选牌、已拿的牌、信仰读等级都保留 |
| progress.codex | 进度 | `MetaState._record_codex`（absorb 内）/ `meta.codex` | 结算 | 不点亮、不计数；要图鉴事实的成就（codex_count / codex_has）暂停并列出 |
| progress.achievements | 进度 | `Achievements.check` / `meta.achievements` + 授予 | 结算 | 不记不授；章节 / 难度解锁、通关照走宿主 |
| progress.stats | 进度 | `DamageStatsLog.append_battle`、`recorder.record_run` | 胜利、结算 | 不写新行，旧行照读 |
| progress.replay | 进度 | `GameFlow._record_replay` → `RunReplays.append` | 胜利 | 不写新回放；旧回放照列、照读 |
| assist.preview | 辅助 | `ActionPreview` | — | 不给预览；实际代价不变 |
| assist.trial | 辅助 | `LayoutTrial` | — | 不给试算台；真实摆放与撤销不变 |

宿主保留：主线通关、教程权益、章节解锁、`MetaState.settled_runs` 的重复结算防护。宿主的 `level` 模块开关含信仰选牌，含义不同，**不迁移**为 progress.xp。

### 交 10 的写点清单（`Mod09Progress.HOST_POINTS`）

| 键 | 宿主调用点（接线时在调用前查） |
|---|---|
| progress.xp | `LevelModule._on_battle` 末尾的 `gain`、`_on_moved`、`pray`、`level_gain` 钩子 |
| progress.codex | `MetaState.absorb` 里的 `_record_codex` |
| progress.achievements | `GameFlow._settle_run` → `check_achievements` |
| progress.stats | `GameFlow._record_damage`、`recorder.record_run` |
| progress.replay | `GameFlow._record_replay` |
| assist.preview | 地图屏调 `ActionPreview.of / relocation / waiting` 处 |
| assist.trial | 背包屏 `LayoutTrial.new` 处 |

### 卡上 A2 逐行实测（free_mode，种子 7，马库斯）

| 卡上要求 | 结果 |
|---|---|
| 同一次胜利重放两次 | 真打一场；同一事件号提交两次：回放簿 1 份、统计 1 行，第二次 duplicate、不写 |
| 同一次撤离重放两次 | 全开 / 关图鉴 / 关成就三组：第二次都是重复结算，`extractions` 只加 1 |
| 关图鉴仍能记成就，缺图鉴事实的成就明确暂停 | 关图鉴：`meta.codex` 空、点亮 0；暂停列表全是 codex_count / codex_has；其余成就与全开时相同 |
| 关成就不阻断通关 | 一个成就不记；章节许诺的解锁照给；图鉴与全开相同 |
| 关经验无新普通选牌，已有欠选不丢 | 先欠 1 次选牌，装闸后报一场胜利 + 走一步：经验不变、欠选仍在；原版同样一场加经验；真打一场照常打完 |
| 关归档不写新回放，旧记录可看，跳过与完整播放胜负相同 | 关后第二场不写；旧回放列得出、读得出，读出的胜负与当场一致 |
| 关预览不改变实际代价 | 预览前后 `run.to_dict()` 相同；有 / 无预览两局走同一步，行动点与体力相同 |
| 关试算不影响真实摆放和撤销 | 关了不给试算台；开着时试算里转一件再撤销，真背包 `to_dict()` 不变 |

### 命令与退出码（Godot 4.7.1 stable a13da4feb，Linux）

| 命令 | 结果 | 退出码 |
|---|---|---|
| `godot --headless --path . --script res://tests/run_tests.gd -- test_mod_09` | 1 套件 58 项断言通过 | 0 |
| 告警（warnings.sh 同步骤，收集器先等 25 s） | 12 条全是基线（11 条 field_kit + `run_module.gd:46`），新增 0 | — |
| 快速层 `bash tools/test.sh`（分离 worktree，`105653463`） | 440 套件 60582 项断言全过；收尾告警 12 条全是基线（11 条 field_kit INTEGER_DIVISION + `run_module.gd:46`） | 1（仅基线告警） |

### 构造 / 真实 / 未接

- 真实：正式章节、真打一场、真 `MetaState.absorb`、真成就定义（`data/achievements`）、真 `RunReplays` 读写（写到 `user://mod09_replays`，测完清掉）、真 `ActionPreview` / `LayoutTrial`。
- 替身：经验闸用节点事件自己的 `battle_finished` 信号报一场「胜利」（真打一场不一定赢）；统计写入用测试回调代替 runs.jsonl。
- 未接：都没接进 GameFlow；**未在 main 生效**。祷告与事件直接给的经验（`level_pray` / `level_gain`）候选不覆盖（不许后注册顶掉别人的钩子），要宿主接线。完整重播（重新模拟）未测，只测了读出的结果。

### 观察（交检验区）

1. `LevelModule.rules()` 是全局静态的一份，无法按局关经验；候选只能在信号层拦（给 last_battle 临时打 smite 记号，调用后撤掉）。正式接线建议在 `gain` 前查开关。
2. `LayoutTrial` 没有 `class_name`，别的脚本只能 preload。

### 请 Codex 定

1. 关经验时，祷告（神坛）与事件给的经验也算「普通经验」一起关吗？候选现在只关了战斗和走深。
2. 宿主现有的 `level` 开关（整个局内成长模块）与 progress.xp 并存、不迁移，可以吗？
3. 关图鉴时 absorb 的结算屏「新点亮」显示 0，而成就里要图鉴事实的那几条暂停；恢复图鉴后要不要补算关闭期间带出过的道具？候选不补。
4. 事件号账（`Mod09Ledger`）存在哪：跟这一局的存档，还是跟局外存档？候选只给 to_dict / from_dict。

### 余量

- 下一张 MOD-12（`collab/mod-12-encounter-r1`）。
