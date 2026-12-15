# 2026-12-15 · 托付修复、旧档升级和追索终态

main 069576c03，沿用[双满夹具](2026-12-15-qa-overflow.md)及[加工和商店原步骤](2026-12-15-qa-batch4.md)。Godot 4.7.1，隔离 HOME，临时探针用 `godot --headless --path <候选> -s <探针>`，套件用 `-s res://tests/run_tests.gd -- <过滤串>`。本轮所列进程退出 0，业务按账本判定。引擎退出资源清理提示另计。

## #1411 · 2cd706e4e

- **退回 [Gift](../../collaboration/qa/未解决区/QA-Entrust-Gift.md)**。[旧档和新档分别跨进程](evidence/2026-12-15-qa-entrust-fix/upgrade.txt)，均从首入口装备后保存，旧版 78a9468ad 写、新版读仍可卖，修复版自写自读拒绝。用 InventoryService.transfer_auto 入桌、sync、cancel_table，再入桌、deal、save 和 RunSave.read。旧档商人 233→220，玩家 50→63，含配发包 7 金，取消当时仍 50。新档强制移入虽可显示价格但成交拒绝，余额不变。[四个种子的商店记录](evidence/2026-12-15-qa-entrust-fix/price.txt)及[连续三次撤离](evidence/2026-12-15-qa-entrust-fix/gift.txt)均为新档，三次 reclaimed，包架无配发包，累计 69 金。未验证界面自然触发或旧版交易中途升级。
- **双满原单通过**。[普通](evidence/2026-12-15-qa-entrust-fix/ordinary2.txt)与[远程](evidence/2026-12-15-qa-entrust-fix/bag2.txt)各自三次读盘短剑均只在仓库一处，编号分别为 101、103。腾位卖掉的是此时仓内全部燧石，包含新入库部分。战败编号 81 从待收转入仓库一次。[额外待领](evidence/2026-12-15-qa-entrust-fix/pending.txt)按 test_qa_entrust_overflow._result 造成功撤离，1×1 棋盘放燧石，1×1 仓库增至五页仍放不下短剑。两轮 save_meta 后重建 FlowSupport，待领 UID 2、flat 1 不变。夹具将空仓换为 6×6，store_pending 返回 1、0，保存重读待领空且仓库一件。此为容量故障注入，未模拟真实扩仓操作。
- **跨档原单通过**。[双档](evidence/2026-12-15-qa-entrust-fix/switch.txt)仅槽 1 预览，切槽 2 和切回均 stale，实物仍在棋盘，封存否、已用 0、余次 1。[旧整箱锁定](evidence/2026-12-15-qa-entrust-fix/old.txt)两种容量均可追加封存且读盘两次不恢复余次。
- [entrust](evidence/2026-12-15-qa-entrust-fix/entrust.json) 251 项，[test_fusion_reform_c](evidence/2026-12-15-qa-entrust-fix/test_fusion_reform_c.json) 24 项，含独立清单双向差集、等量错换、漏标及生成池泄漏负例。沿用[开发简报](https://github.com/oZlUche/packsoudc/blob/2cd706e4e/docs/collaboration/推进/2026-12-15-claude-QA-Entrust.md)的全量退出 1 记录，旧警告未消除。未复跑全量，跨章和最终候选另验。

## #1388 · 4f5caab9f

[test_p05_transfer](evidence/2026-12-15-qa-entrust-fix/test_p05_transfer.json) 429 项。[原双盾 12 组](evidence/2026-12-15-qa-entrust-fix/data.txt)含目标未知、重复、超容量，来源未选中非法值、重复、未知、超容量，三组同号冲突，均拒绝，重读金尘各 1000、两计数 0、来源保留。另两组小数版本读档已归一，成交不作异常。[刷新补槽跨档与切回](evidence/2026-12-15-qa-entrust-fix/history.txt)均拒绝，同档对照正常。仅定向通过。

## #1408 · cd516c654

[状态遍历](evidence/2026-12-15-qa-entrust-fix/check.txt)从 X/c/O、waiting 空历史起，广度优先枚举余次初值 1、3、4。每状态遍历 O 和 A–E、同异章、placed、picked、left、noop。独立按已扣数推余次，仅当前持有者能取回或离章。核对 next、charged 和原状态序列化，888 个状态共 42,624 组无差异。[异常终态](../../collaboration/qa/未解决区/QA-Window-State.md)另列。第三个异常探针仅改变活跃远征在数组中的位置，未规定顺序，不计缺陷。未覆盖实际地图或存档接线。#1403 的牺牲匣与旧包未纳入本轮，真人实机后置。
