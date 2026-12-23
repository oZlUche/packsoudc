# QA-Entrust-Coverage · MOD-364 战斗归档归属收紧 · r3 · fix-06

- 退回：[QA-Entrust-Coverage#qa494](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/%E6%9C%AA%E8%A7%A3%E5%86%B3%E5%8C%BA/QA-Entrust-Coverage.md#qa494) 对 `c064587b7` 的第二轮复测：主干 `20200101-010103_7_n1_free_mode_raider` 三件，replay.json 为 `{"notes":"meeting","version":1,"when":"today"}`，`load_replay` 返回空却被 `archives` 计入，写一场留一后三件被删。
- 分支：原 `fix/QA-Entrust-Coverage-MOD364-Archive-r1`（PR #2355，目标 `collab/mod-10-settle-r1`），头 `c064587b7`，在原 PR 续修。
- 线程：fix-06（修复线六）· 会话 011mv65c · 认领 2026-12-23T09:20Z（暂停解除后恢复）
- 写入范围：`BattleArchive` 归属判定（与 `load_replay` 同一标准）、本单测试与证据。默认 200、回调、同秒次序不动；列表排序、注入部分写失败的回调不扩修。
- 状态：已交付，代码 `afd36b77b`，简报 r3 节，待检验线复测；勿合并。
