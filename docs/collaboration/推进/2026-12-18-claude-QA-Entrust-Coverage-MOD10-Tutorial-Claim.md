# QA-Entrust-Coverage MOD-10 教程奖励 r1（fix-03）

单：[qa-2050](../qa/未解决区/QA-Entrust-Coverage.md#qa-2050) P1 · MOD-161。依据：[主线答复 dispatch165「教程」](acceptance.md#dispatch165)。
分支 `fix/QA-Entrust-Coverage-MOD10-Tutorial-Claim-r1` → `collab/mod-10-settle-r1`（基线 `c26bccbeb`）。认领 `1f5605fe8`，代码 `79ff4628a` + `16425ebba`。未改 #2045 候选文件。

## 原因

1. `TutorialRewards.owed` 跳过找不到的定义（或没有道具库），`claim` 照样记已领；`grant_first_kit` 同理。少发即结清，补回定义也领不到。
2. 开场拒绝、营地跳过先在内存立旗标、发金币道具、记账再写盘；通关结算同样。写失败不退回。
3. 每次读档的 `_migrate_tutorial_ledger` 把「已通关、账本进行中」的段改记 legacy —— 缺件或写失败留下的欠件读一次档就被结清。

## 修复

- `TutorialRewards.missing(chapter, items)`；`claim` 缺件整包不发不记账，返回空。`GameFlow.first_kit_missing()`，开局那套缺件不发不记账。
- 跳过共用 `_skip_all(flags)`：先 `skip_missing()` 预检开局那套和所有未领段，缺一项整次不跳、不改；然后立旗、发、记账、存盘；存盘失败 `TutorialRewards.hold / since / undo` 只退回这次的旗标、金币、券、入库 / 待入库实例、账本、解锁、信物。`decline_tutorial`、`skip_remaining_tutorials` 都走它（旗标进同一次提交）。`decline_tutorial` 写不成时局档保留（原行为）。
- 通关结算：领奖前后取差，`MetaSave.write` 失败时退回教程这一份（其余结算不动），`last_tutorial_reward` 清空，局档保留。
- 迁移只给没有账本行的段记 legacy；「已通关 + 进行中」的段读档时 `_claim_owed` 按同一账本补领一次（领过不再发，仍缺件继续欠，写不成退回下次再补）。

## 测试

`tests/run/test_qa_tutorial_claim.gd` 79 项：缺库 / 缺 salve（领、开局那套、两个跳过入口全不动、不落盘；补回后 250 / 9 件，salve 2 盒）；营地跳过写失败退回 + 重试 + 两轮读回；开场拒绝写失败退回、局档留、旧盘读回再拒绝照发；通关写失败退回 100 / 3 件、账本进行中、旧盘续玩再撤离照发、两轮读回不重奖；写失败后同会话存盘成功且局档被覆盖，读档补领、老档仍 legacy；通关缺 salve 不结清、补回定义读档补领。相关 19 个套件通过，10 个变异全抓到，警告 0。证据 [evidence/2026-12-18-qa-entrust-coverage-mod10-tutorial-claim](../../reports/testing/evidence/2026-12-18-qa-entrust-coverage-mod10-tutorial-claim/)。

## 请 Codex 定

1. 欠件的补领时机：现为读档时自动补领（进仓库，无额外提示）。另可选「下一次结算时」或「基地出征页提示后领」。
2. 补领时不知道那一局带回了什么，不再按 `tutorial_items_carried` 抵扣（现无章开这个开关）。
3. 结算写失败时只退回教程这份，其他结算（见识、解锁等）仍按原行为留在内存。

## 未测

图形界面、真人、实机；新开一局（`new_run`）里的开局那套写失败（不在本单入口内）；有局档时的营地跳过（入口要求不在局中）。

## 补充（按 [claim-2077](../qa/未解决区/QA-Entrust-Coverage.md#claim-2077)）

代码 `020027ee8`：`_claim_owed` 跳过开了 `tutorial_items_carried` 的段 —— 读档补领不知道那一局带回了什么，继续欠，不把未知当零抵扣多发。新增两组用例，`test_qa_tutorial_claim` 共 113 项；变异 11/11；警告 0。

| 场景 | 现用 / 构造 | 结果 |
|---|---|---|
| 开场拒绝写失败 → 旧盘读回再拒绝 | 现用章节，注入写失败 | 内存退回、局档留；重试 250 / 9 件，局档删，读回不重奖 |
| 营地跳过写失败 → 重试 + 两轮读回 | 现用，注入 | 旗标等全退回；重试 250 / 9，两轮读回不变 |
| 两个跳过入口缺 salve / 无道具库 | 构造（拿掉定义） | 整次不跳、不改、不落盘；补回后照表全发 |
| 通关写失败 → 旧局档续玩再撤离 + 两轮读回 | 现用，注入 | 退回 100 / 3 件、账本进行中；重试照发一次、不重奖 |
| 通关写失败后同会话别处存盘成功，局档作废 | 现用，注入 | 读档补领一次（记完成，不记 legacy），两轮读回不重奖 |
| 通关缺 salve → 补回定义读档 | 构造 | 不发不结清；读档补领含 salve |
| 读档补领：只读档 / 已领 / 旧版已发 / 缺定义 / 补领写失败 | 构造账本，注入 | 均不发；补领写失败退回仍欠，撤去故障再读补一次 |
| 带回抵扣：对照（同名 salve 带回） | 构造（临时开第一段 `tutorial_items_carried`；现用章节都没开） | 只发 knife、bandage |
| 带回抵扣 + 写失败 → 旧局档重算 | 构造，注入 | 按实际带回只发两件，两轮重启不重奖 |
| 带回抵扣 + 写失败 + 同会话别处存盘成功 | 构造，注入 | 两轮读档继续欠、不发 |

未覆盖：图形与真人；`new_run` / `try_tutorial` 里开局那套写失败；有局档时的营地跳过（入口要求不在局中）；带回抵扣段在局档作废后的欠件现无补发途径（按答复继续留欠）。
