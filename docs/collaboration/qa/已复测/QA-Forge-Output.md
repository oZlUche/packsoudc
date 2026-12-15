# QA-Forge-Output · 熔铸自动存档已扣料却没有铸牌

**修复候选定向通过。** [#1445 1687ae8cc](https://github.com/oZlUche/packsoudc/pull/1445#issuecomment-7742671169) · [定向报告](../../../reports/testing/2026-12-15-qa-forge-bags.md)。两次重启保留同一铸牌，取回托付再败只入库一枚。待主线独立接入，以下为原始记录。

**严重，待修复。** [返修交接](https://github.com/oZlUche/packsoudc/pull/1428#issuecomment-7740661503) · [复测与账目](../../../reports/testing/2026-12-15-qa-recovery-normal.md)

1. #1428 852c2e87e，free_mode 试验开，种子 1，仓库带刹那战败。下一趟带匕首、鹿角，装备信使背囊，取回刹那。走至休息点 16，铸炉依次放入三件并铸造。出牌槽显示铸牌后不取、不点返回，退出进程，启动新进程继续。
2. 预期材料、炉状态与产出一致。实测铸牌 14 消失，三个输入已扣、炉已熄，档中无 forge_token。再败原键 recovered。#1436 同一自动档读回也缺产物。正常取牌托付再存读则有一枚。仅证实中断恢复，未认定正常返回也丢失。
3. [GameFlow.forge_token](https://github.com/oZlUche/packsoudc/blob/852c2e87e/core/run/game_flow.gd#L2010-L2024) 在 [ForgeScreen.forge](https://github.com/oZlUche/packsoudc/blob/852c2e87e/ui/game/forge_screen.gd#L348-L360) 接收产物前已保存。主线存在相同顺序。请保证持久化时整笔成功或整笔回滚。验收覆盖出牌槽中断、正常取回、直接返回、满包落地、写盘失败及连续读档，产物和材料不重不漏，炉状态一致。暂停熔铸中断恢复路线。
