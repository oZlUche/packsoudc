# 2026-12-15 · QA-Recovery-Identity / QA-Recovery-Legacy / QA-Loss-Conflict（修复线）

基线：`collab/p06-4-recovery` @ `4fcc59b56`（含 P06-3 `e123155b5`）。修复分支 `fix/QA-Recovery`，PR 指回该分支。代码 `6feea4699`。

## QA-Recovery-Identity（严重）

- 原因：`P06Recovery.settle` 只按结算时「带标记的实物还在不在手上、在不在地上」推断取回。取进背包后卖掉 / 放回地上，结算看不到 → 判 left，旧键回 waiting，下一趟再放、再兑现。
- 改法：`RunState._placed`（棋盘 `placed` 信号）见到带 `P06Recovery.TAG` 的实物，记 `RunState.p06_picked[key] = true`，随局内存档（`p06_picked` 键，空不写）。`settle` 判取回 = 记过取回 **或** 结算时不在地上。卖掉、放回地上、托付、重读都不会再判 left；满包没拿进背包不记。取回后那件照普通物品结算，再遗失只会是新键。

## QA-Recovery-Legacy

- 原因：P06-3 试验档的记录是 11 个旧字段、`status = "active"`、没有 `remaining / active_run / charged_runs`。`normalize` 判不合格就原样留着，`place` 只认合法 waiting → 一直占位、放不上。
- 改法：`P06LostPack.migrate_legacy`（`normalize` 先调）：旧字段齐、三个窗口字段一个都没有、旧状态 active、chances 为正整数、原件读得懂 → 迁成 waiting，`remaining = chances`，`active_run = ""`，`charged_runs = []`。只迁一次（迁完已有新字段）；部分新字段、原件读不懂、旧状态不对、次数不对的原样不放行。首次同章放置才扣一次，重读不再扣。

## QA-Loss-Conflict

- 原因：`RunResult.settle` 按编号写去向，两件实物同编号时一件没去向；`P06LostPack.attach` 遇归属不符只改 invalid，结算照样 `absorb`，永久结掉。
- 改法：`RunResult.identity_conflicts`：写去向前查实物编号唯一（同编号不同实例记下）；`attach` 归属不符也记进来。`GameFlow._settle_run` 在 P06 开着、这一局没结过时：有冲突 → 行囊记录和原件标记退回结算前，不 `absorb`（不加 runs / settled_runs、不发物），`result.held = true`，局内档写成「已结束、待结算」。读档回来再判；消除冲突后照常结算一次。

## 测试

- `tests/run/test_qa_recovery.gd` 39：取进背包 → 存读 → 卖掉 → 撤离 = picked/recovered，之后两趟不再放；取进后放回地上再败 = 旧键终止，那件按普通损失或新键；满包对照 left/waiting 2；旧记录迁移正负例 8 条；旧记录读档 → 放上扣一次 → 重读不扣；地上与棋盘同编号 → 暂缓、局外不变、局内档在 → 读档仍暂缓 → 移走副本后只结一次。
- 旧代码对照：18 项不过（另有一例因旧代码不认旧记录直接报错），[证据](evidence/2026-12-15-qa-recovery/mutation_4fcc59b56.txt)。
- `-- p06` 七套件 759 通过；`bash tools/warnings.sh` 新增 0（3 条旧 bake.gd，#1364）。
- 全量（`6feea4699`）：通过 60702 项、445 个套件，SCRIPT ERROR 0、非预期 ERROR 0；EXIT 1 只来自 bake.gd 3 条旧警告（#1364）。

## 待统一验证

- 真实商店界面卖出追索原件后的整趟流程（测试里用「从背包拿走」代替成交）。
- 暂缓结算时界面没有专门提示（结算屏照常打开，但局外没记账）；是否要告知玩家留给 Codex / 作者定。

## 补充：合成、熔铸与消耗后同键复领（#1413 评论 7737670605 / 7737725418）

- 原因：Codex 用的是 4fcc59b56（修复前）。`6feea4699` 的「进背包即取回」已挡住「取进背包再合成」；剩下的缺口是原件没进背包、直接在地上被合成 / 熔铸 / 损毁 —— 结算找不到实例，仍判 left。
- 改法 `P06Recovery.settle`：这一趟已经落地（点上有 `OUT`）且结算时哪都找不到带标记的实例 → 也算取回。只有还躺在地上（或根本没落地）才算没取。
- 测试：`run_consumed_on_ground`（地上直接 `destroy_item`，没进背包 → picked / recovered，下一趟不再放）、`run_craft_three_trips`（噬血骨刺 + 霜腺在地上真实 `fuse_items`，三趟只合成一次，骨刺那份终止）。套件 47 通过；对照 `12d722741` 版 4 项不过，[证据](evidence/2026-12-15-qa-recovery/mutation_consumed_12d722741.txt)。p06 七套件 759 通过，警告新增 0。改动只在 `settle` 一处判断，未重跑全量。

## 补充：结算暂缓的玩家提示（主 Codex #1429 / #1428 评论 7738460377，QA-Loss-Ledger 提示部分）

- 改法：`ResultScreen._build_held`：`result.held` 时撤离、战败都只显示标题牌 + 羊皮纸「结算暂缓，物品归属待核实。本局尚未入账。」（英文同义）；局内档确实写成（`RunResult.held_saved`，`RunSave.write == OK`）才加「局内存档已保留，稍后读档会重新结算。」；不摆账单、保险箱、见识、奖励、领物；唯一按钮「回主菜单」。`GameFlow.held_save_path` / `held_pending()`：暂缓档还在时 `start_refusal` 拒绝另开一局，正常结算时清掉。
- 测试 `tests/ui/test_qa_loss_held.gd`（frame）：撤离 / 战败 × 中 / 英，两句提示、无账单、唯一按钮、226 无裸字、回主菜单、暂缓档在、另开一局被拒且档没被覆盖；写档失败只有第一句。42 项通过；旧结算页 17 项不过，[证据](evidence/2026-12-15-qa-recovery/mutation_held_page_37750064a.txt)。字体 168、结算步骤 177、裸字 226 / 批三、英文 221、文本字段、p06、qa_recovery 均通过；警告新增 0。未重跑全量。
- 待统一验证：三档字号实机截图；QA-Loss-Ledger 其余三项（pack_left 解释、到账 / 待领对照、窗口按钮）待 3B 合流版本，归排查线核对。

## 退回：QA-Recovery-Legacy 残损原件（#1428 评论 7739058912）

- 原因：迁移和放置只查记录字段，不查嵌套原件。`item.origin = []` 时 `ItemInstance.from_dict` 越界（item_instance.gd:310），放置照扣、抵达无实物；删掉 `item.uid` 仍能领。
- 改法：`P06LostPack.item_why`（并入 `why_bad`，迁移 / 放置 / 抵达都先过）：编号为正整数且等于行囊键里的编号、位置是两个数、朝向是数、状态是字典。不合格 → 不迁移、`place` 返回 closed 不扣次、`on_arrive` 不给，记录原样。
- 测试 `run_legacy_broken_item`：位置空数组 / 无编号 / 编号与键不符 / 状态非字典 × 旧格式不迁移 + 新格式不放置不扣次。套件 64；对照 34f27f676 16 项不过，[证据](evidence/2026-12-15-qa-recovery/mutation_broken_item_34f27f676.txt)；越界报错 0。p06 七套件 759，警告新增 0。

## 退回二：Legacy 漏查序号与完整键（#1428 评论 7739290506）

- 改法 `P06LostPack.item_why`：键必须等于 `key_of(run_id, item.uid)`（来源局 + 编号都对上）；`seq` 是数、`def` 是字符串（缺省照旧兼容）。
- `run_legacy_broken_item` 补「状态是数组 / 序号是数组 / 朝向是数组 / 键换了来源局」，旧新两种格式各一遍：不迁移、不放置、不扣次、无报错。套件 80，p06 七套件通过，警告新增 0。

## QA-Recovery-Identity 真实商店成交回归（Codex 评论 7739290506）

- 只加测试，不改代码，没碰一线重建代码。原来的 `board.remove` 对照（`run_sold_then_extract`）保留。
- 新用例 `tests/run/test_qa_recovery.gd::run_real_shop_sale`：
  - 第二趟取进背包、存读。
  - 在当前点开店。商人棋盘摆满了，就像玩家那样把他的货在棋盘里挪一挪，不拿走任何一件。
  - 把原件拖上桌，`sync` + `deal` 真实成交，钱包只多卖价一次。然后 `leave`。
  - 离店后存读：仍记着取回过，原件没有复活，钱包没有多结。
  - 撤离：`picked` / `recovered`，局外资金增量 = 结算余额 + 星资。
  - 重读局外档，资金不变，也没有可续的局。
  - 第 3、4 趟同键不再放，记录保持 `recovered`。
- 对照：新用例单独套在基线 4fcc59b56 的核心上，22 项里 6 项失败（取回标记丢了，旧键第 3、4 趟复活）。记录在 `evidence/2026-12-15-qa-recovery/mutation_real_shop_4fcc59b56.txt`。
- 当前代码：
  - test_qa_recovery 102 项通过。
  - p06 七个套件 759 项通过。
  - test_qa_loss 42 项通过，test_p04_flow 337 项通过。
  - 新增警告 0（只有 bake.gd 原有的 3 条，见 #1364）。
