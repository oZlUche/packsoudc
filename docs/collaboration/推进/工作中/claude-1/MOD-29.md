# MOD-29 · claude-1 工作记录

[任务卡](../../发布/模块化核查与分批改造.md#m29) · [接单流程](../../多线程接单方案.md)

## 认领

- 任务号与轮次：MOD-29 万神院目录与返回焦点 · r1（一线，MOD-27 后）
- 线程号与会话标识：`claude-1`（接力线）· 会话随机标识 `0590c4fe`
- 认领时间：2026-12-18T15:04:23Z
- 基线 SHA：`40243912981b89151de3a4504653f99038d65589`（L1-23 collab/p07-l1-23-marcus-practice-r1）
- 远端分支：`collab/mod-29-pantheon-focus-r1`，草稿 PR 目标 `collab/p07-l1-23-marcus-practice-r1`，候选勿合并
- 目标：取 MOD-18 15f16d09c 的 core/run/mod_18/、专属工具、测试与 UID；万神院目录窗的开窗、建组、行来源、返回与焦点恢复接 MOD-18，注入 P07PantheonMarcusOpen.open
- 允许写入范围：本文件与同级 `MOD-29-evidence/`（含 `.gdignore`）；取件文件；ui/game/p07_pantheon_groups_window.gd 的开窗、建组、行来源、返回及焦点恢复；新增 `test_mod_29_*`、`tools/mod_29_*` 及 UID。不改角色牌、正式设置和全局翻译
- 交件点：A1 接线 + 测试 + 真实窗口证据

## 交件 A1（r1）

- 取件 `3f1a6d18c`：MOD-18 `15f16d09c` 的 core/run/mod_18/（keys / rules / host）、tests/run/test_mod_18_practice.gd、tools/mod_18_practice.gd 与 UID，原样，不带工作记录。
- 代码 `cc811e059`，只改 `ui/game/p07_pantheon_groups_window.gd`：
  - `open_groups(宿主, flow, 配置 = {}, 开发覆盖 = {}, 打开服务 = 缺)`：开不开、行（`_source`）、组键都读 `Mod18PracticeRules`（`all_rows / groups / open`）。原入口（万神院页 `open_play`）不改，仍两参调用，未配置 = 原版一字不差。
  - 马库斯两项经 `Mod18PracticeHost.open(宿主, ID, 按下时目录里的 ID)` 开窗。打开服务可注入，缺 = `P07PantheonMarcusOpen.open`。其余八项照原分支。
  - 回目录（`_back`）先 `host18.close()` 收回路由，再同步：失效的行和空组键拿掉；重新可用的行（带「要选：……」）和组键按目录原顺序补回。只补入口，不开演练窗。滚动回原位，焦点回原 ID，没了给同组最近一项，同组没了换组，全空给【返回】。
  - `close_window` 覆写：关整组目录时路由一起收回（演练窗没离开树也收）。
  - 开关在窗上：`practice_cfg` / `practice_dev`，回目录时现读。不改正式设置和全局翻译，不动角色牌、T17 宿主。
- 测试 `tests/ui/test_mod_29_pantheon_focus.gd`（49 项）：
  - frame_rows（中、英）：未配置同原入口；单关、同关、坏值、覆盖关、覆盖开不补。
  - frame_route：同组连续两轮开协防，重复按只一扇，回来焦点、滚动、组原样；打开服务按 ID 调两次；关整组目录路由收回。
  - frame_off_and_back：演练中关协防，退出后那一行拿掉、焦点给军功牌；重新打开后回目录按原位置补回、不自动开窗、补回的行能开；两项都关时角色组原四项、别的项照常回焦。
  - frame_group_back：候选关了没有行和组键、焦点在【返回】；重新打开同步后组键和行按原顺序补回。
  - frame_entry_fail：军功牌入口给不出窗，不开、目录回来、路由没占着；协防照常；不注入时走原协防演练窗。
- 原 test_p07_pantheon_groups_flow、test_p07_pantheon_marcus_flow 等 9 套（586 项，含本卡）照过；MOD-18 专测照过。
- 真实窗口 [MOD-29-evidence](MOD-29-evidence/)（`tools/mod_29_focus_shot.gd <dir> zh|en wide|narrow`，中英 × 宽 1920×1200 / 窄 1280×1000 各 7 张，共 28 张，4 次都退出 0）：营地万神院页同一宿主上，鼠标点组键 → 键盘确认开协防 → Esc 回（第 1 轮）→ 再开、Esc（第 2 轮）→ 鼠标点协防、演练中关项、Esc 退出：行拿掉、焦点给军功牌 → 军功牌入口失效：点了不开 → 入口恢复，点军功牌、Esc：协防按原位置补回。

### 留给 Codex

1. 正式配置从哪来：这一版（L1-23 基线）没有 MOD-04 的模块开关设置，所以万神院页的原入口仍不带配置，等于原版。开关值的正式来源（设置页或配置快照）要等哪一卡接？
2. 原 `_prune` 改成了双向同步（拿掉 + 补回），名字没改，免得动原测试里直接调它的地方。

### 全量

代码 cc811e059 全量：512 个套件 78283 项断言全部通过，退出 0（约 2320 秒）。静态警告 3 条，都是基线已有的 tools/field_kit/bake.gd，本卡 0 条。
