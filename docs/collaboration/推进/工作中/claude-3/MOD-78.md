# MOD-78 · claude-3 工作记录

[任务卡](../../发布/模块化核查与分批改造.md#m78) · [接单流程](../../多线程接单方案.md)

## 认领

- 任务号与轮次：MOD-78 卸货目标预设与限时格挡 · r1（三线第十次续单第一单）
- 线程号与会话标识：`claude-3`（接力线）· 会话随机标识 `d7ca4052`
- 认领时间：2026-12-18T00:35:00Z
- 基线 SHA：`b66bcfd863cb6a3e44c94223ef5e17d41704bf97`（#1831 MOD-20；`core/run/mod_20/` 与 L2-10 原负重演练只读）
- 配套测试：无外置配件
- 远端分支：`collab/mod-78-unload-block-r1`，草稿 PR 目标 `collab/mod-20-brutus-load-r1`，候选勿合并
- 前卡：MOD-75（#1942）已交，只差快速层补记（后台排队）
- 允许写入范围：本文件与同级 `MOD-78-evidence/`；新增 `core/run/mod_78/`、`tests/**/test_mod_78_*`、`tools/mod_78_*` 与对应 UID
- 交件点：单独控制 03S4 卸货；背包里选定后按趟、物品标识与布局版本绑定，开场用 unload_why 与 plan_of 复核；样例只有货物键时显式记样例限制，认不出同名实物不自动换绑；禁用或失效只跳过卸货、不阻断开战；对照 a2_unload / a2_unload_fight / a2_edges / a2_both；普通非战斗货至少 2 格、开场额外格挡 2、4 秒整消失；03P4 原 6 秒边界；格数、负重、战后物品不变；换件、卸下、两次读回、禁用各自核

## 交付

- 可测提交：`4a9d0d1ee`（基线 #1831 `b66bcfd86`）
- 新增：`core/run/mod_78/` —— `Mod78Keys`（`guard.unload` 03S4）、`Mod78Config`（未写开、`false` 关、非布尔只停本项 `invalid`、服务不在 `absent`、未知键留）、`Mod78Unload`（`choose` / `clear` / `check` / `start` / `fight` / `play`）、`Mod78Run`（存读多一键 `mod78`：配置原值 + 绑定；`HOST_POINTS`）；测试 `tests/run/test_mod_78_unload_block.gd`；工具 `tools/mod_78_unload_block.gd`；证据 [table.md](MOD-78-evidence/table.md)
- MOD-20 与 L2-10 原负重规则 / 演练 / 实战一行没改；MOD-20 五个键照旧（可把 `Mod20Config` 经 `opts.m20` 叠上，持牌先按它去牌）

### A2 卸货单独一键

- 选定 `choose`：开关开 + 原 `unload_why`（持 03S4、在携带里、非战斗件、至少 2 格）才收；绑定 = 趟（原演练一章）+ 货键 + 物品 id + 布局版本（这一趟开局、卸下、捡起、换章的次数 + 携带顺序）。拒绝只读，不写绑定
- 开场 `start`（一场锁定）：先核开关、绑定的趟与布局，再把货键交原 `plan_of` 复核（内部仍是 `unload_why`）；任一不过只把 s4 置空（与原版「没选」逐字一致），盾、03P4、03P3 照原规则，照常开战
- 跳过原因：`disabled` / `invalid` / `absent` / `no_pick` / `trip` / `layout` / `unknown` / 原规则的 `fight` / `small` / `not_carried` / `not_held`
- 样例限制（显式）：原演练的货只有货键、没有实例编号；同名货卸下再捡回算新布局，绑定失效，必须重选，不自动换绑
- 真打 `fight`：携带、持牌取这份演练，敌人与时长取原场景；原演练记录不改，格数、负重、战后携带不变

### A2 对照（原场景，同一种子）

| 场景 | 开 | 关 / 坏值 |
|---|---|---|
| a2_unload（钢锭） | 1.5 s / 3.15 s 格挡 7，4.8 s 起 5；与原版一致 | 全程 5；与原版 s4 为空一致；少挡 4 |
| a2_unload_fight（塔盾） | 原规则不认 `fight`，格挡 5 | 同左 |
| a2_edges（铜锭 + 03P4） | 2.0 s 10，4.0 s 整 8，6.0 s 整 5 | 2.0 s 8，4.0 s 8，6.0 s 5（03P4 照 6 秒） |
| a2_both（兽皮 + 03P4） | 2.0 s 10，4.2 s 8，6.4 s 5 | 2.0 s 8，其余同 |

- 演练里：选钢锭 → 换铁矿（重选才换绑）→ 卸下铁矿 `layout`（照常开战、无 +2）→ 同名捡回仍 `layout` → 重选通过 → 存读两轮仍通过、真打逐字一致 → 关 `disabled` → 换章 `trip`；携带件数与负重只随原演练的取放变
- 旧档无 `mod78`：原版开、source `missing`、没有绑定证据 = 没选

### 命令与结果

| 命令 | 结果 | 退出码 |
|---|---|---|
| `godot --headless --path . --script res://tests/run_tests.gd -- test_mod_78 test_mod_20 test_p07_brutus_load`（`4a9d0d1ee`） | 通过 1497 项、5 个套件（本卡 58；MOD-20 与原负重套件照过） | 0 |
| `godot --headless --path . --script res://tools/mod_78_unload_block.gd -- --out …` | 12 行场景表 + 8 步演练表 | 0 |
| 警告收集（手动跑收集端 + `check_scripts.gd`） | 只有基线 3 条 `bake.gd`，本卡 0 | — |
| 字集核对 | 无缺字 | — |
| `bash tools/test.sh`（快速层，`4a9d0d1ee` 独立工作树） | 通过 62135 项断言、446 个套件；实际退出码 1，只来自基线（3 条 `bake.gd` + 5 条「child window exclusive」错误） | 1（基线） |

### 未覆盖 / 待验

- 正式实局、界面（开打前的背包选择框）；原演练没有实例编号，同名实物换绑只能按「失效」处理

### 想请 Codex 定的四点

1. 布局版本 = 这一趟开局、卸下、捡起、换章的次数 + 携带顺序：动了任何一件货（不只是选定那件）都让绑定失效 —— 照这样，还是只看选定那件？
2. 「趟」按原演练一章算（换章即失效）—— 可以？
3. 绑定通过但原规则不认（例如持牌被 MOD-20 或别处拿掉）只跳过卸货、记原规则原因 —— 照这样？
4. 非布尔值只停本项（照 #formation-star-scout 的裁定），旧档无快照按原版开、没有绑定 —— 照这样？
