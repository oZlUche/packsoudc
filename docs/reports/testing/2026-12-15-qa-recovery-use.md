# 2026-12-15 · 追索取回后再处置

[未解决单](../../collaboration/qa/未解决区/QA-Recovery-Identity.md) · [前次商店及满包对照](2026-12-15-qa-recovery.md)。main 99503baf5，实测 #1413 候选 4fcc59b56，Godot 4.7.1。隔离 HOME，用 `godot --headless --path <候选> -s <临时探针> -- <场景> <材料>`。测试预置物品和触发战败，使用正式操作接口，不修改行囊、结算或次数。未做真人实机、正式 4B 合流或重建验收。

## 三次消耗同一原件

[逐趟记录](evidence/2026-12-15-qa-recovery-use/three.txt)。FlowSupport 默认测试生命 10000，试验开启，free_mode，种子 1、首入口。仓库 allocate_uid 取编号 1，带一件噬血骨刺出发，转为局内 7。run.fail 后 resume，实档生成原键 run-1a27a068c02-2eac1446#000007。只在第一趟追索前另放三份霜腺，后续不补物。每趟新进程同档，装备信使背囊，到达追索点后用 _take 移入背包。用正式 RecipeDef.load_all 表，将带入的霜腺移到地面，CraftingModule.fuse 消耗两件，远程确认托付成品。save 后新建 GameFlow，continue_run 核对封存，战败后再读局外账。

| 追索趟次 | 霜腺仓库编号 | 结算后霜牙编号 | 同一原键结算 |
|---|---|---|---|
| 1 | 3 | 6 | left → waiting，余 2 |
| 2 | 4 | 6、7 | left → waiting，余 1 |
| 3 | 5 | 6、7、8 | left → expired，余 0 |

各趟确实消耗一份霜腺，余额均 0。错误在于已经消耗的骨刺可再领两次。没有证据表明单次托付多发成品或可无限重领。

## 交叉对照

- [配方与时序](evidence/2026-12-15-qa-recovery-use/fuse.txt)。对照 data/authoring/recipes 的 inputs 与 p06_loss.json 的 eligible，直接相交的四张配方全部实际重领。骨刺和霜腺、火焰腺分别生成霜牙、焰牙，钢弩和硬木板生成重弩，重弩和电囊生成雷纹重弩。四组均先从仓库带辅料，成品托付后入库，下一趟同键原料可再次移入背包。霜牙另测不托付成品，或托付后不手动读档，均复现。
- [消耗与转附魔](evidence/2026-12-15-qa-recovery-use/consume.txt)。休息点 16，用匕首、鹿角、取回的骨刺作三个槽位，forge_token 消耗骨刺。带入前两件材料，分别托付铸牌本身，或把铸牌附到短剑并托付短剑。重读战败后仓库保留铸牌或带附魔短剑，附魔来源包含骨刺，旧键又能取回骨刺。另有地面夹具生成辅料的未托付对照。
- 同一证据中，蛮神测试夹具进入节点 16 的神坛，按 altar_screen.offer 的移台、AltarModule.offer、移除顺序调用，献祭骨刺获得 16 经验。侵蚀另以随机种子 1 重复调用 ErodeItemLayer.apply 直至第三层损毁。两者重读再败均可同键取回。前者为服务层验证，后者为直接注入侵蚀效果，未证明自然地图连续触发。
- [未复现旧键复领](evidence/2026-12-15-qa-recovery-use/control.txt)。普通托付点 23、直接远程托付、给骨刺本体附魔后远程托付，均 picked、recovered，下趟 closed。直接附魔未托付再败产生另一局的新键，重领时附魔仍在。用 Forge.make_token 的匕首、鹿角、匕首夹具，InventoryService.enchant 成功后铸牌消失。首次 fusesafe 夹具未装配方表，合成失败，仅计作原件远程托付对照。补齐正式表后另测四张配方。

## 判定依据

[追索结算](https://github.com/oZlUche/packsoudc/blob/4fcc59b56/core/run/p06/recovery.gd#L165-L216)在结算时找带 p06_pack 标识的实物。原件仍在背包或托付格时判 picked，原件已消耗或留在地面时判 left。成品和铸牌不是原件，不能证明这次已经拾取。剩余次数大于零时旧记录因此重新开放。判断以行囊键及局外账本为准，局内编号跨局可能重复。

日志中实物数组依次记录编号、定义、是否在背包、是否在地面、是否封存及状态。end 末项为读盘仓库，next 的布尔值为再次取入背包的结果。实物数组只筛选测试装备和铸牌，短剑另看 transfer 和 end。[退出码](evidence/2026-12-15-qa-recovery-use/exits.txt)均为 0。引擎退出仍有资源清理提示。未修改游戏与仓库测试脚本。
