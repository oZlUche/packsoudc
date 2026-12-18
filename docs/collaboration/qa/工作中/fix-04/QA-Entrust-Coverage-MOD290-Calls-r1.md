# QA-Entrust-Coverage · MOD-290 战斗诊断包丢掉调用关系 · r1 · fix-04

- 原单：[QA-Entrust-Coverage #decision-313-290 第 2 项 / #handoff-290](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/%E6%9C%AA%E8%A7%A3%E5%86%B3%E5%8C%BA/QA-Entrust-Coverage.md#decision-313-290)；线索 #2254 MOD-290.md「发现」
- 线程：fix-04（修复线四）· 会话随机标识 f04-29c4 · 认领 2026-12-18T20:05Z · 修复区统筹分派
- 基线：#1838 `collab/mod-10-settle-r1` 头 `69aabfad4` → 唯一分支 `fix/QA-Entrust-Coverage-MOD290-Calls-r1` → 草稿 PR 目标 `collab/mod-10-settle-r1`（勿合并）
- 写入范围：core/battle/battle_input_codec.gd 编解码双方每件的 calls（目标 UID）与 stopped，旧包缺字段按 0 / false；专项测试与本单证据。不动战斗规则、玩家回放、存档。
- 状态：已交付待复测。代码 `11bb12243`，简报 [推进/2026-12-18-claude-QA-Entrust-Coverage-MOD290-Calls-r1.md](../../../推进/2026-12-18-claude-QA-Entrust-Coverage-MOD290-Calls-r1.md)，证据 docs/reports/testing/evidence/2026-12-18-qa-mod290-calls/runs.txt。
- 下一交接点：种子 41、30 秒三组（无调用、正常编译的测试定义调用、仅测试手设调用），原样本与各自新抓包读回的调用关系、事件、胜方、时长、余血一致；旧无调用包字节不变、缺字段读回 0 / false。
