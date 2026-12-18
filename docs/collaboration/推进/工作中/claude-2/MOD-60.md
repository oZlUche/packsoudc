# MOD-60 · 逃跑去向与共享行动次数（claude-2 认领）

- 卡：[MOD-60](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/发布/模块化核查与分批改造.md#m60)，r1
- 线：claude-2
- 会话标记：`dd8ecb6c4528`
- 认领时间：2026-12-18T00:17Z
- 基线：`87135603f0d2b4c942d5cee99271bea92e67a28a`（MOD-48 #1907）
- 分支：`collab/mod-60-escape-ledger-r1`，草稿 PR 回 `collab/mod-48-escape-menu-r1`，候选，勿合并
- 临时配测（不提交）：#1856 `a7f159cd4` MOD-30 + p07_action_choice{,_practice}；#1859 `53e42e932` MOD-31 + p07_action_ledger{,_cards,_practice}。
- 写入范围：本记录、同级 `MOD-60-evidence/`、新增 `core/run/mod_60/`、`tests/**/test_mod_60_*`、`tools/mod_60_*` 与对应 UID。
- 交件点：A1 选单真实去向一次交 P07ActionLedger.request → A2 余次、取样、开关交叉与重放。
- 余量：本卡后 MOD-64 → MOD-73（待接 2）。

## 交件记录（A1 + A2）

- 代码：`core/run/mod_60/mod60_escape_ledger.gd`（Mod60EscapeLedger）；测试 `tests/run/test_mod_60_escape_ledger.gd`；工具 `tools/mod_60_escape_ledger.gd --table`；证据 [MOD-60-evidence/](MOD-60-evidence/)（table.md、calls.md）。
- A1：账本管阶段、已偷数与格数、余次和版本，选单与取样仍是 48。提交顺序：同请求号回执重放（不同行动拒 `mod60:other_act`，换遭遇拒 `mod60:stale`）→ 两边事实核对 → 凭据的遭遇号与版本 → 账本 why_not → 48 副本 submit → 按实际去向账本 request 一次 → attempt（写失败副本作废）。free、slip 记 stay；flee、chaos 的 leave / battle 记 stay / battle；fight 记 battle。演练余次只校验，提交后照账本回写；只有 slip 扣 1。
- A2：3/3 未偷免费逃不扣（首次实付仍 -1）；另路实偷整理后余 2，免费逃不列（账本 stolen），溜走余 1；余 0 拒溜走，迎战照走；种子 222 掷 84 走、122 掷 85 转战斗（L2-16 判定 1 次）；两键交叉只拿掉本项；选物中与整理中拒；确认前丢物（负重变）拒旧凭据不扣；演练余次被改与账本不一致每行都拒；写失败后同凭据重发只扣一次、趁乱同一取样；两轮读回且两键关后同请求回原回执、不再取样不再扣，结清一次。
- 测试：配套（#1856 a7f159cd4 + #1859 53e42e932，不提交）`test_mod_60 test_mod_48 test_mod_26 test_mod_30 test_mod_31 test_layering` 284 项通过，退出 0；工具退出 0（随机流、物品编号、user:// 不变）。独立版（配测移走、重导入）`test_mod_60 test_mod_48 test_mod_26 test_layering` 75 项通过、跳过 12，退出 0；工具退出 1（只打一行说明）。全量见 PR。
- 已知与未测：本层只在 L2-16 演练上跑，未接正式宿主与存档；其他角色的 flee 只核一次取样不扣。

### 给 Codex 的问题

1. 演练余次与账本不一致时，本层整张选单都拒（`mod60:mismatch:left`），不自动以账本为准改演练。是否认可？还是应直接照账本覆盖演练余次再出单？
2. 写失败时 48 副本里已掷过一次（趁乱在副本的 L2-16 里记了一次），副本作废，重发再掷同一个数。按“不得二次取样”这样算一次是否可以？
3. 回执重放在开关检查之前：读回后两键都关，同一请求仍回原回执。是否与“关项不删已得权益”一致？
4. 整理中（账本 tidy、演练已回页）本层按账本拒为 busy。是否认可 tidy 也算“选物中”？

余量：本卡后 MOD-64 → MOD-73（待接 2）。
