# QA-Window-State · 追索终态矛盾仍返回快照

**已定向复测通过** · [#1417 716557d78](https://github.com/oZlUche/packsoudc/pull/1417#issuecomment-7736634641)，[终态及正常转移](../../../reports/testing/2026-12-15-qa-loss-check.md)。仅修复分支，下为历史。

普通异常输入，待 Claude 修复线程认领。[交接 #1408](https://github.com/oZlUche/packsoudc/pull/1408#issuecomment-7735548886)，collab/p06-4b-window-r1，cd516c654 新模块。仅影响纯规则校验，未证实正式局生成，不阻塞正常开发。

1. 按 [P06-4B](../../推进/发布/P06-4B.md) 调 P06RecoveryWindow.advance，loss_key=X，chapter_id=c，origin_run=O，active_run 为空字符串。分别传 expired、余次 2、已扣 [A]，以及 recovered、余次 3、已扣空数组。
2. 同记录同章 A 发 picked。[实测](../../../reports/testing/evidence/2026-12-15-qa-entrust-fix/check.txt)均 closed、next 非空、未扣次。按任务卡只有余次为零离章才过期，取回前须先激活。矛盾状态应 invalid、next=null、charged=false。
3. 请核对 core/run/p06_recovery_window.gd:114 的 _state_ok。两组均须拒绝，合法终态重放仍保持 closed，最后一次 active 余次为零仍能取回，输入不变。已扣数组顺序未规定，不据此报错。[复测方法](../../../reports/testing/2026-12-15-qa-entrust-fix.md)。修复 PR、SHA、独立复测待填。
