# 新游戏 → 出征准备

脚本 `walks/setup.gd`，`run.sh setup <截图目录>`。截图 4 张。

1. `boot()`，`flow.start_new_game()`，`flow.choose_event(0)` → 弹出教程询问，`game.base().tutorial_ask_open()` 为真。截 `01-tutorial-ask`。
2. `game.base().decline_tutorial()`，`flow.new_run()` → 角色页。截 `02-character`。
3. `setup.next_page()` 返回真 → 装备页（预设标签 `setup._preset_btns`，提示框 `setup.preset_hint_box()`）。截 `03-kit`。
4. 再 `next_page()` → 选地图与难度页。截 `04-map`。

## 坑

- 要继续出发，必须先选出生点：`if sp.needs_spawn: sp.pick_spawn(sp._preview.entry_ids()[0])`。
- 免费模式开局的棋盘没有武器，打仗前要先放一把。
