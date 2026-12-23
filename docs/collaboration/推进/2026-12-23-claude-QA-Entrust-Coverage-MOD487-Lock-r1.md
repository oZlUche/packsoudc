# QA-Entrust-Coverage · MOD-487 失败条件缺说明时放行（P2）· fix-04 r1

原单 QA-Entrust-Coverage「检验线回报与两项 P2 指定分工」fix-04 专属 MOD-487（范围 #main487 / #main494，反例 evidence/2026-12-19-qa-494-events/1838.txt silent 组）。分支 `fix/QA-Entrust-Coverage-MOD487-Lock-r1`，基线 #1838 `collab/mod-10-settle-r1` 头 `32052fc55`，PR #2987 → `collab/mod-10-settle-r1`，勿合并。用户 12-23 明确恢复修复线后接取。不带开发核查模块，不改正式配置，不动 MOD-488。

## 原因

`EventOption.locked_reason` 找到第一条没过的条件后直接返回它的 `describe_in`。调用方（`NodeEvents.option_state`、`choose`、事件屏和休息点屏）都把空串当作「能选」。条件为假而说明为空时，选项显示可选，`choose` 照常执行后果并扣费（反例：扣 7、两个后果各执行一次、事件不再挂起）。

## 改动（只动 core/run/events/event_option.gd）

- 首个失败条件的说明为空或只有空白时，返回已有本地化 `cond.not_met`（「条件还没满足」/「Conditions not met yet」）。仍在首个失败处返回，后面的条件与后果不再检查。
- 有说明的失败、全部通过、后果禁止（`blocked_reason`）路径不变；`hint_when_hidden` 替代显示的逻辑不变（它在界面层，看的是同一个 ok 状态）。

## 测试 tests/run/test_qa_mod487_lock.gd（76 项）

- 静默失败：中、英文 × 空串、空白，locked_reason 与 option_state 都是通用理由；灰掉、choose 两次都拒绝、不扣费、后果都不执行、事件仍挂起、不问后果。
- 首个失败即停：两条都失败时取第一条（静默）的通用理由，第二条一次都没检查；第一条过、第二条静默失败也拒绝。
- 对照：有说明的失败用自身说明；全部通过与无条件时只扣一次 7、每个后果只执行一次、再点不重复；后果禁止用后果理由并拒绝。
- 正式条件：RunRegistry 登记的全部条件默认实例说明都不为空，空说明只出现在测试替身里。

## 结果

见 docs/reports/testing/evidence/2026-12-23-qa-mod487-lock/runs.txt：修复前 30 / 76 失败；修复后 76 项通过；相关 17 套件 1859 项通过；静态警告 0；快速档 474 套件 63533 项通过（放宽脚本时限后重跑，见证据）。

## 未测

正式条件只核了默认实例；按具体配置字段（如空 id）组合出的说明未逐一枚举，但都已由通用理由兜底。界面只经 option_state 间接覆盖，未截图。
