# QA-Recovery-Switch（修复线）

- **来源**：[未解决区 QA-Recovery-Switch](../qa/未解决区/QA-Recovery-Switch.md)，[存读对照](../../reports/testing/2026-12-15-qa-recovery-switch.md)，[交接 #1418](https://github.com/oZlUche/packsoudc/pull/1418#issuecomment-7740842760)。
- **分支**：`fix/QA-Recovery-Switch`，从 `collab/p06-4-recovery` ddfe1b96c 拉出，PR 指回 `collab/p06-4-recovery`。勿合并。
- **和一线的分工**：一线回复它在 2A（`collab/p06-2a-bag-access-r1`），不碰 `_settle_run`、`forge_token`、`ForgeScreen`，没有重叠。

## 原因

`GameFlow._settle_run` 只在 `p06_on()` 时调用 `P06Recovery.settle`。中途关掉试验开关再续局结算，这一局照样进 `settled_runs`，但行囊一直是 active，指着这个已结算的局。之后重新打开开关，`place` 只认 waiting，于是每趟都 closed、不落图，新损失也一直 pending。

## 修复

改动只有 `core/run/game_flow.gd` 一处。

- `P06Recovery.settle` 不再受 `p06_on()` 限制。`settle` 本身只认 `active_run == 这一局`，所以只会给已经开始的追索收尾。
- 结果按记录判断：取回就终止；没取回就回 waiting，次数照 4B 计算。
- 开关仍只管开始新的追索：出发放置（`place`）和留新的一份（`attach`）都照旧受开关限制，全程关着不会新建行囊。

## 测试

新套件 `tests/run/test_qa_recovery_switch.gd`，25 项：

- **没取、关开关后战败**：回 waiting，余 2，不再指着旧局，还是同一份记录。之后关着出发：不放、不扣；关着再败：不扣，也不换成新的一份。重新打开开关后，下一趟放下才扣，余 1。
- **没取、关开关后撤离**：回 waiting，余 2。重读局外档结果一样，也没有可续的局。
- **已取进背包、关开关后撤离或战败**：都判取回并终止。撤离时局外多这一件；战败时关着不留新的一份。
- **取回后远程托付、关开关后战败**：取回、终止，那件走托付。
- **全程关着**：地上的名单装备战败后，不留试验行囊。

结果：

- 对照：同一套件放在 ddfe1b96c 上，25 项里 11 项失败，见 `evidence/2026-12-15-qa-recovery-switch/mutation_ddfe1b96c.txt`。
- 当前代码：p06 八个套件 1597 项通过，新增警告 0。

## 交主线 / Codex 定

1. **已经卡住的旧档**：行囊 active，指着一个已进 `settled_runs` 的局。原件是取回了还是没取，从局外档分辨不出来，属于归属不明。按单子要求不直接补物、不改记录，请主线裁决怎么处理。
2. **开关关着时走到落点**：`_p06_arrived` 仍受开关限制，所以关着走到落点原件不会出现，这一趟结算按没取回处理，回 waiting 且不退次数。要不要让已开始的追索在关着时也照常出现原件，请 Codex 定。

**待统一验证**：全量没跑；和 #1428（取回记录）合流后的同一路线，由检验线复测。
