# 2026-12-15 · 遗失归属冲突与旧档复测

main 38c0d0ea6。Godot 4.7.1，隔离 HOME，临时探针使用 `godot --headless --path <候选> -s <探针>`，以下有效运行退出 0。仅定向，不替代合流验收。

## [QA-Loss-Conflict](../../collaboration/qa/未解决区/QA-Loss-Conflict.md) 已确认

按 test_p06_lost_pack.Protect._start 打开试验，种子 1。取棋盘 shortsword 编号 3 和 _gear 首件 plate_cuirass。用 storage.insert 放入胸甲，异常组在放入前将其 UID 设为 3。保护组再把短剑移入 SafeModule.inventory 并 lock。save、save_meta 后用新 GameFlow 继续，检查两个实例，run.fail 后 resume，重建局外档。disk 依次为本局是否已记账、局数、局内档存在、遗失定义、局外胸甲数、局外短剑数。

| [P06-3 四组](evidence/2026-12-15-qa-loss-check/loss2.txt) | 结果 | 读盘 |
|---|---|---|
| 不放胸甲 | none | 正常结束，无行囊 |
| 胸甲编号 10 | selected | 行囊含胸甲，局外无副本 |
| 重号未保护 | invalid | 已记账一次，局内档消失，无行囊，两件均不在局外 |
| 重号且短剑封存 | none | 已记账一次，局内档消失，只有短剑入账 |

四组先直接结算，另将后两组在战败前实际保存再加载。[e123155b5](evidence/2026-12-15-qa-loss-check/reload.txt) 与 [4fcc59b56](evidence/2026-12-15-qa-loss-check/latest.txt) 读盘仍同时持有两个编号 3，结论相同。异常为注入，未证明正常获取会重号。保护组检验同键跨容器，未人为修改结算输出。首次临时导出缺少新增类注册，编译错误超时 124，补齐临时 Godot 类缓存后重跑，工具失败不算游戏问题。退出资源清理提示另计。

## 两项分支修复

- [#1411](https://github.com/oZlUche/packsoudc/pull/1411) 21a777033。按[原退回步骤](2026-12-15-qa-entrust-fix.md)用 78a9468ad 在装备后和交易待确认时各写一次测试档，种子 1005，独立进程升级。[装备档](evidence/2026-12-15-qa-loss-check/upgrade.txt)确认 UID 7 补记配发来源，商店 37 强制入桌后取消、再入桌成交被拒，玩家 50、商人 233，重读仍在棋盘。待确认档加载后当前商店为空，包回棋盘，余额 50，未延续成交。[三局撤离](evidence/2026-12-15-qa-loss-check/gift.txt)均回收，累计 69 金，包架无配发包。[过滤 test_qa_entrust_gift](evidence/2026-12-15-qa-loss-check/suite.json) 57 项通过。
- [#1417](https://github.com/oZlUche/packsoudc/pull/1417) 716557d78。沿用上轮广度优先遍历，[888 个状态、42,624 组](evidence/2026-12-15-qa-loss-check/check.txt)结果、扣次及输入均无差异。过期有余次、过期无扣次、取回无扣次均 invalid、next 为空且不扣次。已扣数组顺序未规定，末组仅作观察。未外推至持久化接线。

未改游戏或仓库脚本。跨章、最终全量与真人实机未执行。
