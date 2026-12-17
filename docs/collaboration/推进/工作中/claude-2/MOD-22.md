# MOD-22 · 鉴宝预查与鉴定分别停用（claude-2 认领）

- 卡：[MOD-22](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/发布/模块化核查与分批改造.md#m22)，r1
- 线：claude-2
- 会话标记：`3b395a1289cb`
- 认领时间：2026-12-17T18:38Z
- 基线：`0b4a9954082c2cda47ac976dbebc25eded803a26`（L2-12）
- 分支：`collab/mod-22-appraiser-r1`，草稿 PR 回 `collab/p07-l2-12-appraiser-check-r1`，候选，勿合并
- 目标：鉴宝预查与鉴定两个独立键；只读真实演练服务 P07AppraiserCheckPractice，不引入 T30、T32 窗口。
- 写入范围：本记录、同级 `MOD-22-evidence/`、新增 `core/run/mod_22/`、`tests/**/test_mod_22_*`、`tools/mod_22_*` 与对应 UID。原服务、正式数据与存档只读。
- 交件点：A1 预查与换装（check_look、check、plan，T32 四态对照）→ A2 鉴定待选（appraise_look、appraise、appraise_take、round_trip）。
- 余量：本卡后二线还有 MOD-26。

## 交件记录（A1 + A2）

- 键：`appraiser.check`（新的预查）、`appraiser.appraise`（新的鉴定与 08S3 另看一件）。未配置 = 开（同原版）；真假照用；坏值只停这一项；开发覆盖只能关。两键互不依赖。
- 代码：`core/run/mod_22/mod22_appraiser_keys.gd`（Mod22AppraiserKeys.resolve/on/why），`core/run/mod_22/mod22_appraiser_gate.gd`（Mod22AppraiserGate，调用表见 `MOD-22-evidence/calls.md`）。
- 先后：已揭晓待选（pending）优先 → 本键关（`mod22:check_off` / `mod22:appraise_off`）→ 原服务自己的理由。
- A1：T32 四态（处理前、加工后、换剑后、新剑预查后）经门控两键开时与原服务逐态一致；预查键在换剑后关掉时，新剑预查被拒，计划停在「换剑后」，同名新剑不继承旧剑记录；剩余次数、预查记录、动作数不变；换装、卸下、加工、布局、换章照常；旧记录跨章保留。鉴定关时预查照常。
- A2：鉴定关时 look 给出理由且 n = 0，appraise 拒绝，不抽不占次；开回后同一趟还能鉴定，揭晓结果与从未关过一致（抽取流不受拒绝影响）。揭晓后关掉：重抽仍是 pending，非法序号 `pick`，可在原件原槽按展示顺序采用或保留一次，同名另一件不动；第二次采用由原服务拒；开回不退次（`used`）。保留后 08S3 另看一件在关时拒，关上拒绝照常。
- 对照项：无卡、单选项（08S2 少于两条）、非法序号、两次读回（待选仍在，关后可收尾一次）、换章不退、旧单重发与读回后另有动作的旧单（`mod22:stale`）、别章旧单、未知种类（`mod22:kind`）、关后再开与从未关过逐字段相同。
- 同种子四组合与揭晓后收尾表：`MOD-22-evidence/table.md`（`tools/mod_22_appraiser.gd --table`；全局随机流、物品编号计数、user:// 不变）。
- 测试：`tests/run/test_mod_22_appraiser.gd` 84 项。

### 请 Codex 定

1. 键名用 `appraiser.check` / `appraiser.appraise` 可以吗？
2. 预查键关时，已看过的槽「再看一次」（免费、不扣次）也一并拒了。要不要放行（它会写一条重看记录和一个动作）？
3. 揭晓后关鉴定，目前采用和保留都放行一次；保留后若持有 08S3，另看一件按新的鉴定拒绝。这样对吗？
4. 关键时的玩家文字（预查 / 鉴定入口的禁用说明）本卡没做，只给了理由码。接线时由哪张卡出文字？
