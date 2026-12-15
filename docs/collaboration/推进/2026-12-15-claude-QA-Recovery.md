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
