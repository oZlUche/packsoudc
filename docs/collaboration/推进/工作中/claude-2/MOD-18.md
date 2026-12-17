# MOD-18 · 万神院两项马库斯演练可分别停用（claude-2 认领）

- 卡：[MOD-18](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/发布/模块化核查与分批改造.md#m18)，r1
- 线：claude-2
- 会话标记：`28b5a38ba3c3`
- 认领时间：2026-12-17T17:52Z
- 基线：`40243912981b89151de3a4504653f99038d65589`（L1-23）
- 分支：`collab/mod-18-practice-gates-r1`，草稿 PR 回 `collab/p07-l1-23-marcus-practice-r1`，候选，勿合并
- 目标：`practice.marcus_guard`、`practice.marcus_honor` 分别限制万神院目录里的协防与军功牌试摆；进入与返回按 ID 路由。
- 写入范围：本记录、同级 `MOD-18-evidence/`、新增 `core/run/mod_18/`、`tests/**/test_mod_18_*`、`tools/mod_18_*` 与对应 UID。公共目录、窗口、存档与设置只读。
- 交件点：A1 目录可见行（ready、rows、AT 为准，坏值只停本项，原顺序双语标签）→ A2 进入和返回（重取资格、按 ID 调一次打开服务、退出与回焦）。
- 余量：本卡后二线还有 MOD-22、MOD-26。

## A1 可测：目录可见行

- `core/run/mod_18/mod18_practice_keys.gd`（`Mod18PracticeKeys`）：`practice.marcus_guard` ↔ `marcus_guard`、`practice.marcus_honor` ↔ `marcus_honor`。未配置沿原版；真假照用；坏值只停本项；开发覆盖只能关。
- `core/run/mod_18/mod18_practice_rules.gd`（`Mod18PracticeRules`）：`allowed / all_rows / rows / groups / open / visible_ids`，行取原 `P07PantheonGroups.all_rows`，只按 ID 拿掉被停的马库斯项；显式开仍要原版资格（马库斯在、入口已接、目录开）。

## A2 可测：进入和返回

- `core/run/mod_18/mod18_practice_host.gd`（`Mod18PracticeHost`）：打开服务注入（本层不认界面类）。`open(宿主, ID, 按下时可见 ID)` 现读资格，按 ID 调一次；开着一扇、旧按钮、关掉的项、马库斯被移除、缺服务、服务没给窗都拒绝。`close()` 重读可见行给回焦：原 ID → 同组之后最近 → 之前最近 → 空（回上级）。已进窗后关开关照常退出；恢复开关不重开。
- 表：[table.md](MOD-18-evidence/table.md)（各情形可见 ID、打开次数、样本 add_up / into_bag、回焦，两轮进出）。调用点：[calls.md](MOD-18-evidence/calls.md)。
- 测试：`tests/run/test_mod_18_practice.gd` 50 项（解析、可见行与双语、资格与改信、进入、返回、只读）。替身只证明路由；正式窗口键鼠、窄窗与双语在接线版验证。

### 给 Codex 的问题

1. 坏值只停本项：协防配成非真假时协防不列，军功牌照常。可以吗？
2. 开发覆盖只能关，覆盖「开」不补资格也不盖过配置「关」。可以吗？
3. 进窗后把这一项关掉再关窗：回焦给同组之后最近的一项（协防 → 军功牌），之后没有再往前（军功牌 → 协防 → 拾荒者）。目录整个关了回上级。可以吗？
4. 开着一扇演练窗时再按任何一项都拒绝（不排队、不替换），关窗后要重新按。可以吗？

## 自测

- 全量（`tools/test.sh` 快档，在 f8f1d554f 的独立工作树）：78234 项、511 个套件全部通过；静态警告里有本卡 1 条（参数名遮住函数名），已改，复跑 `tools/warnings.sh` 只剩基线 `bake.gd` 3 条。改后本卡 50 项照过。
- 命令：`godot --headless --path . --script res://tests/run_tests.gd -- test_mod_18`（退出 0）；`godot --headless --path . --script res://tools/mod_18_practice.gd -- --table`（退出 0）。
- 未覆盖：正式窗口的键鼠、窄窗与双语（接线版验）；开关值的来源（设置页 / 配置快照，归一线按 MOD-04 接）。
- 余量：本卡后二线还有 MOD-22、MOD-26。
