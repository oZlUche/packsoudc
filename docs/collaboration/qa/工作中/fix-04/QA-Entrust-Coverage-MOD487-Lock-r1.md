# QA-Entrust-Coverage · MOD-487 失败条件缺说明时放行（P2）· r1 · fix-04

- 原单：[QA-Entrust-Coverage「检验线回报与两项 P2 指定分工」fix-04 专属 MOD-487](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/%E6%9C%AA%E8%A7%A3%E5%86%B3%E5%8C%BA/QA-Entrust-Coverage.md#main487)；反例 reports/testing/evidence/2026-12-19-qa-494-events/1838.txt（silent 组）
- 线程：fix-04（修复线四）· 会话随机标识 f04-487q · 认领 2026-12-23T09:25Z · 用户 12-23 明确恢复修复线后接取
- 基线：#1838 `collab/mod-10-settle-r1` 头 `32052fc55` → 唯一分支 `fix/QA-Entrust-Coverage-MOD487-Lock-r1` → 草稿 PR 目标 `collab/mod-10-settle-r1`（勿合并）。不带开发核查模块，不改正式配置，不动 MOD-488。
- 写入范围：core/run/events/event_option.gd `locked_reason`（首个失败条件说明为空时回落已有本地化 `cond.not_met`）；对应测试与本单证据。
- 状态：已交付待复测。代码 a763d48e1（core/run/events/event_option.gd + tests/run/test_qa_mod487_lock.gd 76 项，修复前 30 失败）；相关 17 套件 1859 项、快速档 474 套件 63533 项通过，静态警告 0。简报 推进/2026-12-23-claude-QA-Entrust-Coverage-MOD487-Lock-r1.md，证据 reports/testing/evidence/2026-12-23-qa-mod487-lock/runs.txt。
- 下一交接点：静默失败条件灰掉并显示通用理由，choose 拒绝、不扣费、不执行后果、保留挂起；有说明的失败、全部通过、后果禁止三组对照不变，正常选项只执行一次；中英文。
