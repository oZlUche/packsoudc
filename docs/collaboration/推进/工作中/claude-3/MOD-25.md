# MOD-25 · claude-3 工作记录

[任务卡](../../发布/模块化核查与分批改造.md#m25) · [原卡](../../发布/P07-L2-17.md) · [接单流程](../../多线程接单方案.md)

## 认领

- 任务号与轮次：MOD-25 暗记、探头与抢先一步 · r1（三线，MOD-24 后）
- 线程号与会话标识：`claude-3`（接力线）· 会话随机标识 `54735b54`
- 认领时间：2026-12-17T18:23:30Z
- 基线 SHA：`00021421e14a429d66d6fedbdaf30571d38b8eef`（L2-17；侦察状态 `core/run/faith/p07_andreus_combos_scout.gd` 与十牌演练只读）
- 远端分支：`collab/mod-25-scout-r1`，草稿 PR 目标 `collab/p07-l2-17-andreus-combos-r1`，候选勿合并
- 前卡：MOD-24（#1850）代码、记录、证据已交，只差快速层补记（局部暂停点）
- 允许写入范围：本文件与同级 `MOD-25-evidence/`；新增 `core/run/mod_25/`、`tests/**/test_mod_25_*`、`tools/mod_25_*` 与对应 UID。不改 T08、偷取及支付、公共地图或战斗
- 交件点：A1 01P4 暗记、01S3 探头分开；A2 01S1 抢先一步独立；三键八组合、无牌及缺服务、按敌两次存读、取消及旧请求前后表

## 交付

- 可测提交：`44c4fdaba`（基线 L2-17 `00021421e`）
- 新增：`core/run/mod_25/` —— `Mod25Keys`（三键：A1 `scout.mark` 01P4 暗记、`scout.probe` 01S3 探头；A2 `opening.rush` 01S1 抢先一步；未设置 = 原版开；坏值记 invalid、本项照默认）、`Mod25Config`（未知键留、缺服务 = absent 全停、`to_dict` / `from_dict`）、`Mod25Scout`（行走、探头、行动、偷袭比例与首动全调原规则）、`Mod25Run`（一敌一份记录的存档多存 `mod25`、`HOST_POINTS`）；测试 `tests/run/test_mod_25_scout.gd`（184 项，原侦察状态 + 原 raid / first_strikes 真算）；工具 `tools/mod_25_scout.gd`；证据 `MOD-25-evidence/table.md`
- 侦察状态、十牌演练、T08、偷取及支付、公共地图、战斗一行没改

### A1 暗记与探头

- 暗记关着：这一步交原规则时「持暗记」按没持算，走完原样写回（持牌事实不动）。照常行走、接敌、探头；首达的点照记已访问但不给层；重开后走过的点不再是首达，不补层。已有的层照算（问题 1）
- 探头关着：预览（probe_why）与提交（probe）都在调原规则前拒绝 `disabled`，不扣、不记；开着时选好点数、关后再提交同样拒绝；取消（不提交）无消耗。已付的探头留着，不补买、不转移，洞察按原记录结清
- 两键分开：只关一个时另一个与原规则逐字一致；全开八行与原 `ROWS` / `compare` 逐字一致；五张图直达路线、坏入口、无路照原规则

### A2 抢先一步

- 开场快照 `lock(state, cfg, rush_held)` 一次读开关：关着回基础偷袭比例与原首动，侦察记录不动，不加战中输入；快照之后再改开关不影响这一场（问题 3）

### 存读

- 按敌两次存读：记录、已访问、层、已付探头、费用读回一致，开关读回；旧档无 `mod25` = 全开；数字按整数读回

### 阻断调用点

- 原规则的 walk 读记录里的 `mark`，probe_why 读 `probe_card`，没有开关入口。本层临时改这一步交出去的副本（不进存档），探头在调原规则前拦。交一线的最小接口：`walk(s, to, opts)` / `probe(s, n, opts)` 收 `opts.off`（`Mod25Scout.BLOCKED`）；raid / first_strikes 已经收普通 rush 布尔值

### 命令与结果

| 命令 | 结果 | 退出码 |
|---|---|---|
| `godot --headless --path . --script res://tests/run_tests.gd -- test_mod_25`（`44c4fdaba`） | 通过 184 项断言 | 0 |
| 同上 `-- test_layering` | 通过 12 项 | 0 |
| `godot --headless --path . --script res://tools/mod_25_scout.gd` | 前后表（八组合 × 八行 + 五图直达 + 开关表） | 0 |
| 警告收集（手动跑收集端 + `check_scripts.gd`） | 只有基线 3 条 `bake.gd`，本卡 0 | — |
| 字集核对 | 无缺字 | — |
| `bash tools/test.sh`（快速层，`44c4fdaba` 独立工作树） | 通过 62249 项断言、452 个套件；退出码 1 只来自基线（3 条 `bake.gd` 整除警告 + 5 条「child window exclusive」错误） | 1（基线） |

### 未覆盖 / 待验

- 正式实局、真人、实机（宿主接线后）；T08、偷取及支付不归本卡

### 想请 Codex 定的四点

1. 暗记关着时已有的层照算（不清、不冻结成 0），只停新层 —— 照这样？
2. 探头关着时预览也回 `disabled`（不显示可买点数），已付的照结清 —— 照这样？
3. 抢先一步按开打前一次快照，战中改开关不影响本场 —— 照这样？
4. 交 `opts.off` 最小接口，本层先临时改副本 —— 可以先这样交？
