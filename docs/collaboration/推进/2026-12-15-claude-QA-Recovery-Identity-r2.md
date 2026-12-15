# QA-Recovery-Identity（4 r2）· 开包装不全不再删包、只记已开不再删来源（修复线）

记录 [QA-Recovery-Identity](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/未解决区/QA-Recovery-Identity.md) 严重 · 证据：[压力样本](https://github.com/oZlUche/packsoudc/pull/1466#issuecomment-7746142468)、[异常对照](https://github.com/oZlUche/packsoudc/pull/1466#issuecomment-7746160594) · 规则：[开包四问第 4 条](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/acceptance.md#parcel-delivery) · 候选 `collab/p06-4-open-parcel-r2` `f48f31ad9`（[#1466](https://github.com/oZlUche/packsoudc/pull/1466)）· 修复分支 `fix/QA-Recovery-Identity-r2` → `collab/p06-4-open-parcel-r2`。一线确认这单由修复线在它的分支上修，它接 4B 时在修完的 SHA 上继续。

## 原因

1. **装箱有上限**：`P06ParcelTrip.box_of` 加高到 64 行就把已装进去的部分返回。`GameFlow.open_parcel` 先 `take` 取走局外包，再装箱，不核对件数就提交。宽 6 时，45 件能装完，46 件起开始丢。
2. **不核对条目**：`P06MapParcels.instances` 遇到读不出的条目直接跳过（7 件变 6 件），重复键也照收，开包不检查。
3. **读档补完只看已开标记**：`finish_on_load` 只要局内记着 opened、局外还是同一包，就把局外包取走。局内没有容器时，这一包就两边都没了。

## 改了什么

`core/run/p06/parcel_trip.gd` 与 `core/run/game_flow.gd` 的开包段。

**装箱**
- `box_of` 的起始高度取「总格数 ÷ 宽」，上限取「每件按最长边各占一段」的总和。到上限一定装得下，因为首个合适位置从上往下放，每件都落在前面各段之内。
- 只有全部装下（`complete`：容器里正好是这些实例）才返回容器，否则返回 null。

**开包前核对**
- `open_why` 新增 `contents_why`：条目非空，每条都有非空且不重复的键，定义存在。不满足返回 `WHY_UNREADABLE`，节点上不显示开启。
- `open_parcel` 先只读（`of`，不 `take`）。还原出的实例数必须等于条目数，装箱件数必须等于包的件数，否则返回 `WHY_UNREADABLE` / `WHY_BOX`，包和局内都不动。界面沿用「没能开启，包裹还在原处。」。
- 核对全过才 `take`、挂容器、记 opened。

**核对依据**
- 开启时随局内档写 `trip.tx = {keys: 包里各条的键, count: 容器总件数}`。写盘失败整笔退回时一起清掉。

**读档 `finish_on_load` 返回四种结果**
- 只在局内已开、且局外仍是同一包时才动。
- 容器在，且依据的键和件数都对得上（修复前的局内档没有依据，只比件数）→ `LOAD_FINISHED`，补完取走，存局外档。
- 只记了已开、没有容器 → `LOAD_RESTORED`，退回开启前，局外包不删，存局内档。
- 有容器但对不上 → `LOAD_HELD`，这一趟记 `held`，存局内档。之后 `open_why` 返回 `WHY_HELD`，`box_here` 为否，不给线索。局外包原样，下一趟照常可开。
- 局外包已经不在时什么也不动：容器缺了也不从别处补发。

不加新文字。待核时要显示的那句「正在核对包裹，暂时无法开启。」按主线安排，由一线接 4B 时随 `HOLD` 一起做。现在暂缓时节点上不显示任何包裹操作。

## 测试

新套件 `tests/run/test_qa_open_parcel_identity.gd`，共 87 项，约 28 秒：

| 组 | 内容 |
|---|---|
| `run_box_sizes` | 地上 39 / 40 / 70 件板甲战败后开包：容器件数等于包的件数，续局读回不变，局外包只取走一份。另验装箱函数：三件全装下，混入一件没有定义时不给容器 |
| `run_unreadable` | 一条定义读不出、两条同键：不能开、不显示，硬开也不开，包原样，没有容器 |
| `run_opened_only` | 局内只记已开、没有容器：读档退回开启前，局外包在内存和盘上都还在，局内档也退回；之后能开，件数完整，开后只剩容器可取 |
| `run_interrupted` | 双写中断分四种：依据对得上、旧档无依据，都补完且只剩容器；容器少一件、依据键不符，都暂缓，不能开不能取、不给线索，暂缓写入局内档，再读仍暂缓，撤离后局外包仍是原包 |

| 命令 | 结果 |
|---|---|
| 导入 / `tools/check_scripts.gd` | 退出 0 / 1373 个脚本无解析错误 |
| `-- test_qa_open_parcel_identity` | 87 通过 |
| 变异：恢复 64 行部分装箱、去掉开前核对、读档见已开就取 | 36 项失败。39 件仍正常，40 和 70 件丢件，与 QA 的 45 / 46 分界一致。见 [mutation_old_open.txt](evidence/2026-12-15-qa-recovery-identity-r2/mutation_old_open.txt) |
| `-- test_p06`（8 个套件，含开包与界面） | 523 通过 |
| `tools/warnings.sh` | 除 bake.gd 旧 3 条外 0 条 |

## 留给一线、主 Codex 与排查线

- 一线接 4B（`P06ParcelOpen.decide`）时：`tx` / `held` 是一线这边的持久依据，可以并进 4B 的凭据。`WHY_HELD` 对应 4B 的 `HOLD`，届时补上待核那句文字。
- 暂缓的这一趟结束后，容器余物照常清掉，局外包不受影响。暂缓之后由谁、按什么依据解除，没有入口，请主 Codex 定。
- 未测：自然局能否达到 46 件以上（QA 也未证明）、切槽旧窗口、真实拆堆后的部分取再中断，留排查线在合流版本上补验。

## 退回一 · 容器里的东西被换仍补完（#1485 评论 7747820784）

**原因。** 读档补完（`finish_on_load`）只比来源键和总件数，没看容器里实际是什么。QA 改存档，把容器中的板甲换成大法师之杖，键和 7 件总数都不变。补完照常取走局外包，板甲就没了。

**改了什么。**

- 开包时 `tx` 多记 `uids`：包里第 i 条装成了容器里哪一件（和 `keys` 同序，`GameFlow.open_parcel`）。
- 新增 `P06ParcelTrip.print_of(inst)`：种类加状态（含堆叠数），整数和浮点一视同仁，不含编号和位置。
- 新增 `P06ParcelTrip.box_matches(box, p, items, uids)`：
  - 有 `uids`：第 i 条必须正好是容器里那一件，种类和状态都相同，编号不重。
  - `uids` 存在但不是数组，或长度不对：算对不上。
  - 没有这一项（更早的局内档）：每条各配容器里一件种类和状态都相同的，不重复配。
  - 两种情况都要求容器里没有多出来的东西。
- `finish_on_load` 在原有的键和件数检查之外，再要求 `box_matches`。对不上就暂缓，局外包原样（沿用已有的 `LOAD_HELD`）。
- 读档时 `tx` 整个过一遍 `MapGraph.normalize`，件数和编号还原成整数。

**测试。** `run_swapped` 用 1 件板甲，种子 1 遗失、60 开包，和 QA 一致。七种情况各连续续局两次：

| 情况 | 结果 |
|---|---|
| 对照（不改） | 补完，板甲在容器里 |
| 存档里板甲改成法杖 | 暂缓，局外包原样（板甲还在来源），盘上也在 |
| 同上，局内档没有 `tx` | 同上 |
| 同上，`tx` 只有键和件数 | 同上 |
| 板甲状态多一项 | 同上 |
| `uids` 首尾互换 | 同上 |
| `uids` 不是数组 | 同上 |

| 命令 | 结果 |
|---|---|
| `-- test_qa_open_parcel_identity` | 172 通过 |
| 变异：`finish_on_load` 去掉 `box_matches` | 36 项失败，六种异常全部误补完。见 [mutation_no_contents.txt](evidence/2026-12-15-qa-recovery-identity-r2/mutation_no_contents.txt) |
| `-- test_p06`（8 个套件） | 523 通过 |
| `tools/check_scripts.gd` / `tools/warnings.sh` | 1373 个脚本 / 除 field_kit 外 0 条 |

`tx.uids` 也可以并进 4B 的凭据。
