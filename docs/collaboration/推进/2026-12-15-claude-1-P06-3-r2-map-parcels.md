# P06-3 r2 · 每张地图一个遗失包裹（claude-1 简报）

- 卡：[P06-3 r2](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/发布/P06-3.md)，会话 `7b922fcd`
- 分支：`collab/p06-3-map-parcels-r2`（基线 `5b83712af`，不含 2A 与旧 3～5），PR [#1454](https://github.com/oZlUche/packsoudc/pull/1454) → `collab/p06-2-protection`，候选，勿合并
- 代码：`d0d26b5ef`（核心、结算接入、存读、独有扫描、战败明细、专属测试与截图工具）+ 样本工具（本简报同一提交）
- 变更记录：v11.90

## 做了什么

### 1. 按地图记一包（`core/run/p06/map_parcels.gd`，`P06MapParcels`）

- 分组键 = 正式地图的稳定定义 id（`ChapterDef.id`）。尺寸、难度、种子、出生点不分组。教程章（`hidden_by_unlock`）和试玩切片（`profile == slice`）不参与，返回空图 id，一律不碰包裹。
- 存在 `MetaState.map_parcels`（图 id → 一包），没有不写键，老档逐字节不变。一包：`{map, event = 失败那一局的 run_id, started = run_id 里的开局毫秒, at, items: [{key = run_id#局内编号, item}]}`。
- 只在战败结算时动。按 `RunResult` 已分好的去向（托付、牺牲、回包架、匣消耗先走）取 `lost`，逐件分到三处，每件只去一处：
  - **入包**：可持久化的自有实物全部入包（装备、包、材料、未用消耗品、堆叠），没有价值排名和件数上限。复制原件，保留耐久、词条、品质、锁定、侵蚀、堆叠和其余永久状态；清掉基石、临时赐福、本金、不参战、生长阶、带进标记；不占编号（uid 记 `ItemInstance.NONE`），位置归零。嵌套按实物只记一次（棋盘上每件本来就是一个实例）。
  - **不可保留**：本局试验配发（来源 `trial`）、券（记在钱包上）、回不了局外的。钱包、委托物、随身之物、商人未成交品、已消耗品、容器里没拿走的余物本来就不在去向里。
  - **暂缓**（归属不明）：定义读不到、同一件列了两次、独一道具在别处已有（仓库、包架、待领、集市、其他图的包、暂缓区、这次保住的）。原件原样进 `MetaState.parcel_holds`，不进包、不丢、不能开。去向认不出（不在已知六种里）也整笔暂缓。
- 提交（`commit`，和局外结算同一次 `MetaSave.write`）：
  - 同一事件再来 → `duplicate`，不动。
  - 已有包是更晚出发的那一局 → `stale`，不覆盖（迟到的旧结算）。
  - 有入包的 → 新包整份替换旧包（`created` / `replaced`）。
  - 没有入包、有暂缓 → `held`，旧包原样（归属不明不算空）。
  - 合法空损失 → 清掉同图旧包，不生成空包（`cleared`；本来就没有为 `empty`）。
- 成功撤离（包括换尺寸进同图、没开就撤）不算包裹，包原样。

### 2. 开关按出发状态收尾

- `RunState.p06_parcel`：出发时试验开关开着就记 true（存进局内档，只在 true 时写键）。
- 结算时动包裹的条件：出发时开着 **或** 现在开着 **或** 这张图已经有包。所以：中途关掉照样入包；全程关着又没有包不新增；关着但同图有包照真实失败覆盖；中途开了也算（不因设置变化跳过结算）。符合 [QA-Recovery-Switch](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/未解决区/QA-Recovery-Switch.md) 主线修订第 1 条。

### 3. 结算接入（`GameFlow._settle_run`）

- `absorb` 之前算计划（只读，独有扫描看入账前的局外），`absorb` 不是重复结算时再提交，和局外其余变化同一次写盘。重复结算（`settled_runs` 命中）什么也不动。
- 写盘失败：局外文件不变，这一局的档留着（是失败前最后一次局内存档）；重开继续那一局，再次失败才结算、只入一包。内存里这次算好的结果随下次成功写盘落地，那时 `settled_runs` 已有这一局，局内档按已结算删掉，不会再结一次。

### 4. 独有占用（`UniqueItems.owned_ids`）

- 多扫包架、所有图的包和暂缓区。新参数 `skip_parcel`：同图结算时那张图的旧包不算（马上就要放掉）。商店、奖励、制作等走 `UniqueItems.can_give` 的入口自动不再给第二件。

### 5. 存读与旧档

- 包、暂缓、历史各一个键，没有不写。读回时整数还原、每件过一遍 `ItemInstance.from_dict` 再写回（逐字节往返）。读不懂的包不丢不发，原样进 `parcel_history`（不能开、不挡新包）。
- 第一轮遗失行囊（`lost_pack` 键）：
  - `waiting`，或第一轮 3 的 `active` 且没有 `active_run`（从未被哪一局领走）、定义还在、原图没有更新的包 → 迁成原图一包，旧次数作废；之后不再写 `lost_pack`，再读不会再迁。
  - `active` 且有 `active_run`（已被某一局领走）、`recovered`、`expired`、读不懂、原图已有更新的包 → 原样进历史区，不复活、不补发、不挡新包。
- 基线没有第一轮的局内追索字段，「未结算旧局先核对局内实物」在本分支没有对象；原 r1 局内档里的追索实物按普通局内实物结算。

### 6. 战败明细（`core/run/p06/parcel_ledger.gd` + 结算页，展示沿用 3B）

- 只在这一局参与了包裹时，继续键右边多一枚「逐件去向」，展开成可滚动明细：**已保住**（托付 / 牺牲匣送回 / 回到包架）、**遗失**、**不可保留**（含「匣子消耗」）、**去向待核实**。同组同名同说明合一行，堆叠按件数。
- 只说本次结果：遗失行不写位置、次数、能不能找回。文字最少版本，措辞请 Codex 定。

### 7. 给 P06-4 的接口与样本

- `P06MapParcels.of(meta, 图id)` 读包；`instances(包, items)` 出新实例（编号为 `ItemInstance.NONE`，由接收方编号）；`count_of(包)` 件数（按堆叠）；`take(meta, 图id, event)` 先核事件再整包取走（和开包那一步同一次写盘）；`unique_ids(meta, items, skip)` 独有扫描。
- 真实样本：`tools/p06/parcel_sample.gd` 跑一次正式战败（free_mode 种子 1，8 条、按堆叠 10 件），输出见 [parcel_sample.json](../../reports/testing/evidence/2026-12-15-p06-3-r2-parcels/parcel_sample.json)。
- 开包、落点、探查都不在本卡。

## 验证

| 项 | 命令 | 结果 |
|---|---|---|
| 专属 | `godot --headless --path . --script res://tests/run_tests.gd -- /test_p06_map_parcels /test_p06_parcel_ledger` | 133 项通过，退出 0 |
| 相邻 | 同上 `-- /test_p06 /test_unique_281 /test_p02_ledger /test_result_ /test_meta_progression_319 /test_save_interrupt_1202 /test_save_` | 16 套 1234 项通过（另 1 项是过滤词 `/test_meta_save` 没命中，不是用例） |
| 完整 | `bash tools/test.sh --full`（`d0d26b5ef`） | 60250 项 / 442 套全过，SCRIPT ERROR 0；退出码 1 只因警告闸：基线 `tools/field_kit/bake.gd` 的 3 条旧 INTEGER_DIVISION（#1364），本分支新增 0 条 |
| 静态 | `bash tools/warnings.sh` | 共 3 条，都是旧的 `tools/field_kit/bake.gd` INTEGER_DIVISION（#1364），本分支 0 |

专属覆盖（`tests/run/test_p06_map_parcels.gd`、`tests/ui/test_p06_parcel_ledger.gd`）：

- 先走一趟（真实流程）：A 带甲乙丙丁，甲远程托付、乙进匣；战败后丙丁在 A 包、甲乙不在、试验背囊不可保留，入包 + 不可保留 + 暂缓 = 遗失件数；A 换 large 尺寸未开撤离，包逐字不变；B 战败自成一包、A 不变；A 用 small 再败，包只认这次事件、上一包条目一条不剩、B 不变；局外存读两图都在、逐字节相同。
- 规则：生成 / 重复 / 替换 / 迟到不覆盖 / 空损失清包 / 没有包空手不写键 / 试验配发与券不可保留 / 独一冲突暂缓且旧包不动 / 去向认不出整笔暂缓 / 同件列两次 / 撤离、教程、切片不参与。
- 一件：永久状态保留、临时层清掉、不占编号、原件不改；件数按堆叠；读出实例；事件对不上不取、对上整包取走。
- 独有：任一图的包算已有、商店奖励不再给、同图结算不算旧包、另一图再丢同一件独一 → 暂缓。
- 存读：空档不写键；五种旧行囊状态（迁一次 / 进历史）、旧键不再写回、再读不变；原图已有更新包；读不懂的包进历史。
- 开关：出发开中途关、全程关、关着但有包、出发关结算开。
- 写盘失败：局外文件不变、局内档留着、重开继续再败只入一包、盘上和内存一致、再结算是重复。
- 明细：四种去向各进一组且只进一组、遗失件数 = 入包件数、读明细不改账；独一冲突进待核实；没参与和撤离不列；界面展开 / 收起 / 五十行滚动 / 中英文。

截图（`tools/p06/parcel_ledger_shot.gd`，中英 × 小中大，每组账单 / 展开 / 滚到底，滚到底最后一行完整可见，那次入包 36 件）：[evidence/2026-12-15-p06-3-r2-parcels/](../../reports/testing/evidence/2026-12-15-p06-3-r2-parcels/)。

## 请 Codex 定的

1. 试玩切片（`slice_ruins`）按「无持久战利品 / 不碰正式档」排除了，是否该参与。
2. 券（制式券、精锐券）在棋盘上战败时按「钱包」排除，算不可保留。
3. 明细文字（组名「遗失」「不可保留」、遗失行不写说明）。
4. 写盘失败的语义按现有结算：盘上不变，重开回到失败前的最后一次局内存档，不在内存里回滚。

## 待统一验证

- 真人体验、实际设备；与 P05 交付合流后核对加工字段（本卡按整份 `state` 复制，没有挑字段）。
- 开包（P06-4）接上后的「开了就消耗」「同趟读档不重抽」。

## 下一步

按看板接 P06-4 r2（探查与开启），PR 指向本分支。
