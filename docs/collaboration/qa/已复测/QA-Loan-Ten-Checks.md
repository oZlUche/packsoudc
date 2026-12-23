# QA-Loan-Ten-Checks · 两项定向测试缺口

[主线实测及输出](../../../reports/testing/2026-12-16-p07-loan-ten.md) · 两项仅涉及测试，交检验线分别安排。两个目标不同，分别按原分支领修，避免和在做的开发提交覆盖。不阻塞无关开发。

## A · P07-L2-18 预览前后比较

[#1682](https://github.com/oZlUche/packsoudc/pull/1682) 的 e4d337160 和 d3135a372 均在[布局测试第 173 行](https://github.com/oZlUche/packsoudc/blob/d3135a3729603331146b89da48864ab48466af99/tests/run/test_p07_loan_layout.gd#L171-L173)把预览后的同一个对象与自身比较。即使预览误写，单靠这条断言也发现不了。目标 `collab/p07-l2-18-loan-layout-r1`。

期望调用前保存不共享引用的快照，成功与无空位拒绝均核布局、内容、借用身份和撤销历史不变。用隔离负例证明误写会被检出。主线独立对照两版均通过，未见实际物品变化。

## B · P07-L1-18 概率说明格式

[#1677](https://github.com/oZlUche/packsoudc/pull/1677) 的 [a0d36933c 第 344 行](https://github.com/oZlUche/packsoudc/blob/a0d36933cdc921c427563d97ff2296b34dc11353/tests/run/test_p07_andreus_ten.gd#L344) 对含百分号的卡面说明做格式化。Godot 4.7.1 无头筛选 `/test_p07_andreus_ten`，101 项通过且退出 0，但 run_chaos 产生 `String formatting error: unsupported format character`。目标 `collab/p07-l1-18-andreus-ten-r1`。

期望保留 85%、70%、20% 和两个负重参数的数值断言和说明，复测既看退出码也核日志。只涉及测试文字。游戏写档问题另见 [QA-Action-Ledger](../未解决区/QA-Action-Ledger.md#ten-write)。

### 2026-12-17 · [独立复测与证据](../../../reports/testing/2026-12-17-qa-ten-write.md)

A · #1697 35a83632b 通过 1274 项，隔离注入成功与拒绝两处误写均被检出。B · #1701 730f11f36 通过 101 项，未再报百分号错误。两项定向归档，主线核对最新目标后合流。

### 主线合并回读 · 2026-12-17

依据上方[检验线独立复测](https://github.com/oZlUche/packsoudc/pull/1705)，核原目标及现有差异后按被测头合并。已回读 PR 与目标分支。

- [#1697](https://github.com/oZlUche/packsoudc/pull/1697) 头 `35a83632b` → `collab/p07-l2-18-loan-layout-r1`（合前 `15ef53c63`），合并 [20a8c62f0](https://github.com/oZlUche/packsoudc/commit/20a8c62f0c876552f5ad93aac48ae0cfd77af499)。
- [#1701](https://github.com/oZlUche/packsoudc/pull/1701) 头 `730f11f36` → `collab/p07-l1-18-andreus-ten-r1`（合前 `c7e9b3f14`），合并 [fd957be9f](https://github.com/oZlUche/packsoudc/commit/fd957be9fc500b4feba63ddbbe4634770dd13006)。

#1697 的预览检测所在布局实现相对原基线只改注释，新增行程和界面样本另见[新版实测](../../../reports/testing/2026-12-17-p07-sun-guard-loans.md)。#1701 的实际差异只有测试说明中三个百分号转义，目标分支新增的用例和断言不改。上述独立复测数字专指原被测头。
