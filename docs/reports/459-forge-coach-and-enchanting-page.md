# 459 · 营地铸炉的教程与百科（铸牌与附魔）

## 目标

作者 2026-12-05：「营地的附魔铭牌增加教程和百科页面」。营地（休息点）的铸炉此前没有任何讲解，百科只有「铸炉」一页（讲怎么铸），铸牌附魔没有单独的页。作者选「铸炉」页不列表（卡片 A）后紧接着改口「不对，也要列表」，所以「铸炉」页下面加三个槽的对照表。

## 产出

| 文件 | 内容 |
|---|---|
| `data/authoring/coach/forge.json` | 第一次进铸炉屏的 5 步讲解：三个槽 → 背包（拖 / 双击 / 右键）→ 试算便条 →【铸牌】键（三件熔掉、一座炉一次）→ 出牌槽（压到武器上 = 附魔，指向百科新页） |
| `ui/game/forge_screen.gd` | `_show_coach`（开屏后延一帧放；看过记进 `coach_seen`；炉熄了不放）、`coach()`、`coach_rect(id)`（`slots` = 三槽合起来，其余同 `spot_rect`，全局坐标） |
| `data/authoring/help_pages/enchanting.json` | 新机制页「铸牌与附魔」（背包分类第 11 页）：铸牌是什么、怎么附魔、覆盖、哪些不能附、前缀与悬浮窗那一行、出厂附魔 |
| `data/authoring/help_pages/forge.json` | 「相关」加上「铸牌与附魔」 |
| `core/forge/forge.gd` | `Forge.codex_lines()`：三个槽各按材质 / 用途 / 稀有度列一组，全从 `data/authoring/forge` 的表算（时机：什么时候、方向与冷却系数、多久一次；效果：攻式 / 守式一档的句子与前缀、攻守、几阶与基础句倍数；数值：各自的乘数） |
| `core/text/encyclopedia.gd` | `FORGE_PAGE`：「铸炉」页正文与「相关」之后接对照表（同「合成」页列配方的做法） |
| `core/text/ui_text.gd` | `forge.codex_*` 中英文 |
| `tests/ui/test_forge_coach_459.gd` | 步骤与目标、互链、对照表三槽齐全、第一次放讲解 / 走完不再放 |
| `tests/content/test_help_pages.gd` | 机制页 56 → 57 |

## 关键决策

- 讲解只在铸炉还能用时放：炉熄了再进来只是取牌，讲了也用不上。
- 对照表放在「铸炉」页而不是新页：表讲的是怎么铸，新页讲铸出来以后的事。
- 稀有度的兜底行（default）不列：稀有度只有 0～5，兜底行玩家碰不到；材质 / 用途的兜底行写「其它」。
- 效果槽只列一档的基础句（数值按表的 base），升阶 / 附带只写到哪一档开始有。全展开每行要多两句，先少再多。

## 验证

`bash tools/test.sh forge_coach_459` 等相关套件（forge / encyclopedia / english / coach / bare / help）全过；全量与警告见 PR。

## 遗留

- 升阶、附带各自加的是什么，表里没写（在铸炉屏放进去时的三行里能看到）。
