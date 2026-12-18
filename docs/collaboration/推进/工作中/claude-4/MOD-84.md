# MOD-84 · 返程整批换料和单件拆分 · claude-4 认领

| 项 | 值 |
| --- | --- |
| 任务 | [MOD-84](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/发布/模块化核查与分批改造.md#m84) |
| 轮次 | r1 |
| 线程 | claude-4 |
| 会话标记 | c4-fbfa39d7 · 673f51cf |
| 认领时间 | 2026-12-18 01:10 UTC |
| 基线 | `180e5f001bd527be15919b8cdb6d63df8453408d`（#1928，MOD-69） |
| 分支 | `collab/mod-84-return-exchange-r1` → `collab/mod-69-return-gate-r1` |

## 写入范围

本记录与同级 `MOD-84-evidence/`；新增 `core/run/mod_84/`、`tests/**/test_mod_84_*`、`tools/mod_84_*` 及对应 UID。返程原服务、MOD-69 实现、真实持牌、判定流、存档、注册表、界面与双语总表只读；公共入口与正式接线交一线。

## 下一交件点

A1：swap_offer、split_offers 与实际提交分别核 07S1、07S3；按批次版本、原 UID 集与目标约束提交，互斥结清，共用一次落地；关一项不吞另一项，全关时旧待选仍能 keep_batch，战中暂存不弹选择。核最高品级缺料、同名不同件、绿色换两件同类白物且总卖价不超原价；报价后关项、战后恢复、连点两种选择、存储失败重试，核原件去向、新 UID 和地面数，不能二换或重抽。

## 交件（2026-12-18）

代码与测试 `8d3a21fe0`；证据 [MOD-84-evidence/table.md](MOD-84-evidence/table.md)（`tools/mod_84_exchange.gd` 输出）。

### A1（亲测：L2-08 演练 LOOP 图，MOD-69 之上，持 07S1 + 07S3）

- 两个键：`return.swap`（07S1 整批换）、`return.split`（07S3 单件拆）；默认开，坏值只停本项；存档键 `mod84` = 两键开关 + 已办回执
- 报价 `Mod84Exchange.quote`（只读，不动随机流）：批号、批次版本（章:批:状态:选择:UID 集）、原 UID 集、换来的那件、每件可拆绿件的两件白与卖价合计、可留
- 提交 `swap / split / keep` 带回执，依次核：同号重发 → 原回执；这批已结清 = settled；版本或 UID 集不对 = stale；本项没开 = 本键原因；目标与此刻原报价不一致 = target；都过才调原 swap_batch / split_item / keep_batch，三者互斥，结清后共用一次落地
- 关换：拆照常（等选照停）；关拆：换照常；两项都关：新批不停下等选直接落地（= 未持），旧待选仍能留；持牌原位不动

### 对照（证据表）

- 最高档缺料：不报换，提交也拒（no_swap）
- 同名不同件：只剩一种白时拆成两件同名白，各有新 UID、都记从原绿件拆来；拆按 UID，不按名字
- 绿换两白：golden_wheat（卖价 7）→ bitter_endive、meat_scrap（合计 4），同类白、合计不超原价
- 报价后两项都关：换、拆拒（disabled），留照常，原件落地
- 战中暂存：遭遇里命中只暂存、不报价（held）、地面 0；遭遇结束才等选，再照报价换
- 连点：先换成了，再拆、再换、再留都是 settled，地面一件，不能二换
- 存档失败重试：同号重发 = 原回执；回到存前重交同一回执 = 同一件、同一 UID、演练一字不差（不重抽）

### 存读

- 等选中两轮 JSON 往返：演练、开关、回执一字不差，报价一样；旧档无 `mod84` = 两项都开

### 阻断调用点

- 原 `_can_choose` / `swap_batch` / `split_item` 直接看是否持 07S1 / 07S3：本层在会生出待选的一次调用里把没开的那张牌暂时从持牌拿出、结束放回原位（`Mod84Exchange.BLOCKED`、`Mod84Run.HOST_POINTS`），正式接线要一个选择闸门

### 命令与结果

| 命令 | 结果 | 退出码 |
|---|---|---|
| `godot --headless --path . --script res://tests/run_tests.gd -- test_mod_84`（`8d3a21fe0`） | 通过 35 项 | 0 |
| 同上 `-- test_mod_69` / `-- test_mod_19` / `-- test_p07_scavenger_return` | 通过 26 / 52 / 1028 项 | 0 |
| `godot --headless --path . --script res://tools/mod_84_exchange.gd` | 五种开关 × 换 / 拆 / 留 + 七种情形 | 0 |
| `WARN_PORT=6086 bash tools/warnings.sh` | 只有基线 3 条 `bake.gd`，本卡 0 | 3 |
| 字集核对 | 无缺字 | — |
| `SKIP_WARNINGS=1 bash tools/test.sh`（快速层） | 61779 项通过、1 项失败：test_damage_popups_339「同时三条反应名互不重叠」（UI 飘字随机偏移，与本卡无关；同一提交单跑该套件 3 次均通过 70 项）；非预期 ERROR 只有基线 5 条子窗口独占 | 1 |

### 未覆盖 / 待验

- 正式实局、真人、实机、界面、双语；选择闸门接线归一线；演练 replay 照原服务重放，不知道两键

### 想请 Codex 定的四点

1. 两项都关时新命中的批不停下等选、直接落地（与未持一样），只有之前已在等选的批还能「留」—— 照这样？
2. 报价后关项，提交报本键原因（disabled / invalid），不报 target —— 照这样？
3. 回执的批次版本只含章、批号、状态、选择与 UID 集（不含页面戳），所以地上其它变化不让报价过期 —— 照这样？
4. 存档失败后回到存前重交，靠原演练的批次流与 UID 计数恢复得到同一件，本层不另存报价 —— 照这样？

### 余量

本卡交出后，按 main `d83f5cc7a` 发布表（[角色暂停](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/acceptance.md#role-scope)）：MOD-88 暂停不领；claude-4 待接 MOD-94 → MOD-95 → MOD-96，共 **3**。本卡只做已认领范围，未追加。下一张 MOD-94。
