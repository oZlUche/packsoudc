# QA-Recovery-Identity 整合候选（修复线）

- **来源**：
  - [未解决区 QA-Recovery-Identity](../qa/未解决区/QA-Recovery-Identity.md)
  - 主 Codex 裁定（[#1428 评论 7741391737](https://github.com/oZlUche/packsoudc/pull/1428#issuecomment-7741391737)）：无法分辨是否曾拾回的旧 expired 保留原始终态和已结算收益，资格按未确认，不恢复追索、不补发、不追回，只限对应键，不挡新遗失；完整扣次不足以证明从未拾回；新旧记录按同一标准，当前与归档一致。
- **分支**：`fix/QA-Recovery-Identity-int`，从 `collab/p06-5-rebuild` 06ca6380d 拉出，再合入以下两支，冲突只在 `_settle_run` 和 development.md，两边都保留。只作整合候选，不合并任何开发 PR。
  - `fix/QA-Recovery` 852c2e87e：拾取记录、暂缓结算、旧档残损。
  - `fix/QA-Rebuild-Trail` a761afec4：扣次凭据格式。

## 可信依据

- `P06Recovery.settle` 判定这一趟确实没取回时（没进过背包，还躺在地上或根本没落地），在记录上加一条 `left_runs`（`note_left`）。只记已扣过次的远征，同一趟不重复记。
- `P06Rebuild.loss_state` 判 expired，除原有条件（remaining 0、没有进行中、扣次格式合法）外，还要 `proof_ok`：`left_runs` 与 `charged_runs` 一一对应，不多不少、不重复，也没有别的远征。
- 旧记录没有 `left_runs`，按未确认处理：原终态、扣次和已结收益都不动，不恢复、不补发、不追回。这只影响那一个键，新的遗失照常生成新键。
- 当前记录和登记簿都走同一函数，所以是同一标准。
- 一线测试只改了三处夹具，都是给构造的已到期记录补上凭据：`test_p06_rebuild._expired`、五种状态里的 `dead`、`test_p06_lost_pack` 里的整份比对。`test_qa_rebuild_trail` 的正例也补了凭据。

## 测试

新套件 `tests/run/test_qa_identity_int.gd`，19 项：

- **三趟都放下、没取、战败**：到期，三条凭据等于三趟扣次，判 expired，存读后资格说明里判定相同。
- **取回后卖掉（离开背包）、撤离**：取回并终止；后两趟不再放，旧键不给资格，也不是 expired。
- **旧代码结出的到期**（扣次齐全、没有凭据）：判未确认，不给资格。凭据只有两条、混进别的远征、凭据重复，也都判未确认。不恢复追索，原终态与扣次原样。

结果：

- 对照：把 `recovery.gd` 和 `rebuild.gd` 换回合流后、加凭据前的 3af86a926，19 项里 6 项失败，旧记录仍给资格。见 `evidence/2026-12-15-qa-identity-int/mutation_merge_3af86a926.txt`。
- 当前代码：
  - p06 十个套件 1779 项通过。
  - qa 四个套件 200 项通过。
  - test_p04_flow 337 项通过。
  - check_scripts 通过，新增警告 0。

**待统一验证**：
- 全量没跑。
- 熔铸、合成、托付在整合候选上的整局路线，以及写盘失败，交检验线复测。熔铸中断另见 #1445，本分支没有合入。
