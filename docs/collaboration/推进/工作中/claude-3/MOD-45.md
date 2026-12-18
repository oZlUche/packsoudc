# MOD-45 · claude-3 工作记录

[任务卡](../../发布/模块化核查与分批改造.md#m45) · [35～37 答复](../../acceptance.md#chaos-risk-soup-tray) · [接单流程](../../多线程接单方案.md)

## 认领

- 任务号与轮次：MOD-45 采集到熬汤共用物品记录 · r1（三线，MOD-44 后）
- 线程号与会话标识：`claude-3`（接力线）· 会话随机标识 `14a10c1e`
- 认领时间：2026-12-17T20:49:46Z
- 基线 SHA：`35f80f4d5b8a4791634f561e3f7f9f30b58762c0`（#1832 MOD-21 快速层补记提交；`core/run/mod_21/` 与花匠演练只读）
- 配套测试：仅取 #1868 `cf6611a322ae537166c3dd427116dab07dc822ea` 的 `core/run/mod_36/`、`tests/run/test_mod_36_*`、`core/run/faith/p07_trial_soup*.gd` 及 UID，只在临时副本配测，不提交
- 远端分支：`collab/mod-45-garden-meal-r1`，草稿 PR 目标 `collab/mod-21-gardener-seed-r1`，候选勿合并
- 前卡：MOD-44（#1882）代码、记录、证据已交，只差快速层补记（后台排队）
- 允许写入范围：本文件与同级 `MOD-45-evidence/`；新增 `core/run/mod_45/`、`tests/**/test_mod_45_*`、`tools/mod_45_*` 与对应 UID
- 交件点：A1 作物按实例从 Mod21Garden 记载移交给 Mod36Soup（来源、章号、UID、入囊与消耗），预览与提交核同一批原料；A2 章一 n4 亲采梨 + 红果串，熬汤 1 种 3 盾 / 留籽 3 种 9 盾 / 无历史关留籽 3 盾，直接开战 9 盾无汤，半血自动喝一次

## 交付

- 可测提交：`878c727ea`（基线 #1832 `35f80f4d5`）
- 新增：`core/run/mod_45/` —— `Mod45Keys`（不新增键：采集四项 `gather.transplant` / `gather.taste` / `deal.soil` / `harvest.graft` 归 MOD-21，`soup.new` / `seed.new` 归 MOD-36；MOD-36 按文件路径取，不在时熬汤三步拒 `mod45:mod36_absent`）、`Mod45Config`（一份表拆两边；坏值只停本项，MOD-21 原表的坏值 = 开在本层改成关、原因 invalid）、`Mod45Meal`（`row` / `rows` / `stamp` / `look` / `fight` / `eat` / `verdict`）、`Mod45Run`（存读 + `HOST_POINTS`）；测试 `tests/run/test_mod_45_garden_meal.gd`；工具 `tools/mod_45_garden_meal.gd`；证据 `MOD-45-evidence/table.md`
- MOD-36 文件不进本支：配套副本 = 本支 + #1868 `cf6611a32` 的 `core/run/mod_36/`、`tests/run/test_mod_36_soup_seed.gd`、`core/run/faith/p07_trial_soup.gd`、`p07_trial_soup_drink.gd` 及 UID（临时工作树，不提交）。本支单跑 39 项（不在 → 只拒不写），配套副本 108 项
- 原演练、MOD-21、MOD-36、T36 一行没改

### A1 作物按实例移交

- 同一份 `P07GardenerSeedPractice` 记录：`Mod45Meal.row` 按采集开关经 `Mod21Garden.reason_of / own_pick` 交出 UID、物品、来源、章、在手、消耗（`gone`）、入囊原因、亲采、可生吃；熬汤三步在 `Mod21Garden._with` 里调 `Mod36Soup.look / fight / eat`，两边看同一批原料、同一个入囊判定
- 移交行实测：自然（natural）、移种（plain → p3）、借地（shop → s3）、接枝（gift → s4，舍掉的那件 `given`）、自带（own，不入囊）、赠送（gift，未接枝不入囊）
- 预览带本层戳 = 关着的键 @ 章 @ 日志条数 @ 两件移交行。提交先认同号重发（只回第一次），再拒：同 UID `mod45:dup`；提交的两件不是预览那两件（亲采梨换赠梨）`mod45:swap`；戳变（开关、换章、已耗、任何一步）`mod45:stale`，附新预览；赠梨未接枝 = 原 `not_counted`；不带预览直接交已耗件 = 原 `gone`。拒时钱、在手、用牌、经验、留籽、战斗数都不动（证据第三节逐行前后快照）
- 尝鲜关：预览后关拒旧单，按新预览照熬 9 盾；熬汤关：预览 / 带汤开战 `soup_off`，生吃照常（尝鲜 3 经验）；留籽关：此前记下的梨照算，新两种不记
- 下锅、开战、两轮读回经验变化都是 0，尝鲜历史不被下锅写入

### A2 实扣与战斗

- 章一 n4 亲采梨 + 红果串：单持熬汤 1 种 3 盾（两件实扣、记一次 06S1）；可留籽 3 种 9 盾达标；无历史关留籽 1 种 3 盾，没记下的两种列明；直接开战 9 盾但汤没备好，不算
- 经验：自然亲采梨 3、移种普通点件 3（06P3 关 0）、仅靠接枝的赠梨 0（算数不发）、尝鲜四种已满 0
- 旧籽与满额：先吃梨记下，关留籽后熬南瓜 + 红果 = 旧籽 1 种 3 盾；开着时梨 + 南瓜记满两格，红果不再记 = 2 种 6 盾
- 战中（T36 用例，kit bare，9 盾带汤）：正好半血 110/220 不喝；首次低于一半喝一次 +24；致死不喝。同号重发只回第一次，不扣料不开战；两轮读回后同号重发仍只回第一次
- 全开时与直接调 `Mod36Soup` 的演练记录、战斗摘要逐字一致

### 阻断调用点

- 原演练 `fight / soup_look` 只收两件 UID、不收预览戳：熬汤确认统一走 `Mod45Meal.fight(p, cfg, rec, {soup, row, id, look})`（`Mod45Run.HOST_POINTS`）

### 命令与结果

| 命令 | 结果 | 退出码 |
|---|---|---|
| `godot --headless --path . --script res://tests/run_tests.gd -- test_mod_45`（本支 `878c727ea`） | 通过 39 项（MOD-36 不在：只拒不写） | 0 |
| 同上（配套副本：本支 + #1868 `cf6611a32`） | 通过 108 项 | 0 |
| 同上 `-- test_mod_36`（配套副本） | 通过 72 项 | 0 |
| 同上 `-- test_mod_21` | 通过 78 项 | 0 |
| 同上 `-- test_qa_gardener_taste` | 通过 19 项 | 0 |
| 同上 `-- test_p07_gardener_seed` | 通过 2086 项、3 个套件 | 0 |
| 同上 `-- test_layering`（配套副本） | 通过 12 项 | 0 |
| 同上 `-- test_p07_trial_soup`（配套副本另取 #1868 的 T36 原测试，只跑不提交） | 通过 65 项 | 0 |
| `godot --headless --path . --script res://tools/mod_45_garden_meal.gd`（配套副本） | 移交行 + 四种开战 + 拒单快照 + 经验 + 喝汤 | 0 |
| 警告收集（配套副本，手动跑收集端 + `check_scripts.gd`） | 只有基线 3 条 `bake.gd`，本卡 0 | — |
| 字集核对 | 无缺字 | — |
| `bash tools/test.sh`（快速层，`878c727ea` 独立工作树） | 通过 62860 项断言、447 个套件；退出码 1 只来自基线（3 条 `bake.gd` 整除警告 + 5 条「child window exclusive」错误） | 1（基线） |

### 未覆盖 / 待验

- 正式实局、真人、界面文字；MOD-36 合流后本支单跑的 39 项自动变成 108 项

### 想请 Codex 定的四点

1. 赠梨经 06S4 接枝换进囊后，原规则算数、可以下锅（只是不发尝鲜经验）；本层照原规则放行，没另加「赠送件一律不下锅」—— 照这样？
2. 同名换件按 UID 认：预览的两件和提交的两件 UID 不同就拒 `swap`，哪怕同名同来源 —— 照这样？
3. MOD-21 原表把非布尔值当原版开着，本层按 35～37 答复改成只停本项（关、invalid）—— 照这样？
4. MOD-36 不在时普通开战（不带汤）也一并拒，不由本层代走原演练 —— 照这样？
