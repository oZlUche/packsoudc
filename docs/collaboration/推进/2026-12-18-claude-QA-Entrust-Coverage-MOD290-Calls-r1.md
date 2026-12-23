# QA-Entrust-Coverage · MOD-290 战斗诊断包丢掉调用关系 · fix-04 r1

原单 [QA-Entrust-Coverage #decision-313-290 第 2 项](../qa/未解决区/QA-Entrust-Coverage.md#decision-313-290)（移交 [#handoff-290](../qa/未解决区/QA-Entrust-Coverage.md#handoff-290)；线索 #2254 MOD-290.md「发现」）。分支 `fix/QA-Entrust-Coverage-MOD290-Calls-r1`，基线 #1838 `collab/mod-10-settle-r1` 头 `69aabfad4`，PR #2294 → `collab/mod-10-settle-r1`，勿合并。

## 原因

`BattleInputCodec.encode` 每件只编 uid、def_id、tags、stats、rules、linked、attached、loaded、power_mult，没有 P04-4 的 `CompiledItem.calls`（调用目标 UID）与 `stopped`（被调用、停自主）。诊断包解回来全是 0 / false：被调用的那件恢复自主出手，驱动件的调用找不到目标，重跑与原战斗对不上。实战、玩家回放、存档不经过这层。

## 改动

- core/battle/battle_input_codec.gd：`calls != 0` 时写 `calls`，`stopped` 为真时写 `stopped`（无调用的包字节不变）；解码 `calls` 缺 = 0、`stopped` 缺 = false，不猜丢掉的关系。
- tests/battle/test_qa_mod290_calls.gd（31 项）：
  - 种子 41（先抽一次）、30 秒三组：无调用（长剑 + 短剑）、正常编译的测试定义（test_p04_call 的驱动摆在被调用物右边，`BattleCompiler.compile` → `resolve_calls` 配出关系）、仅测试手设（#2254 构造）；每组调用方在我方、对方各一次。逐项核读回的每件 [uid, calls, stopped]、原战斗与抓包重跑的 `BattleDiagPack.compare`（胜方、时长、逐事件、最终资源）为空、解后再抓第二轮两方逐字一样且重跑一样。
  - 旧包：无调用不写新字段；有调用只写调用方 calls 与被调方 stopped；去掉字段的包读回全 0 / false，重跑 = 同一双方清掉关系后实打（不补关系）。

## 结果

见 docs/reports/testing/evidence/2026-12-18-qa-mod290-calls/runs.txt：修复前 13 / 31 失败（手设组胜方 1 → 0，同 #2254；正常编译组第 1 条事件起不同）；修复后 31 项通过；相关 9 套件 719 项通过；静态警告 0；快速档 461 套件 62781 项通过。

## 可达性与未测

- 正常编译的调用只来自测试定义（`CallItem` 只在 tests/battle/test_p04_call.gd 出现，data/ 里没有正式物品用它）；正式内容目前组不出调用，未证明玩家胜负受影响。
- `core/run/calibration/battle_factor.gd` 用同一编解码做「拿掉一件」：现在调用关系会随包保留；拿掉的是被调用物时调用方的 calls 指向不在场的 UID（出手时记「没有被调用物」），拿掉的是驱动件时被调用物仍停手。这是校准语义，本单未改，留 Codex 定。
- 未改战斗规则、回放、存档。
