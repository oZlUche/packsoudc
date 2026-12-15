# QA-Recovery-Switch · 已结算远征仍占用追索行囊

**待修复，开发包试验档。** [交接 #1418](https://github.com/oZlUche/packsoudc/pull/1418#issuecomment-7740842760) · [存读对照](../../../reports/testing/2026-12-15-qa-recovery-switch.md)。限制切换开关的存档路径，其他开发继续。

1. 06ca6380d，free_mode 种子 1，托付试验开。从仓库带刹那战败，同章再出发，行囊放置，余 2。未取时存档回菜单，关掉试验后继续并战败。重新开启，连续三趟带胸甲同章出发并战败。
2. 期望已结束的局不再独占行囊，重新开启后剩余机会可用。实际旧局已入 settled_runs，行囊仍 active 指向旧局。三趟均 closed、落点 -1、余 2，新损失 pending。重建显示 recoverable 但无法追索。未证实删除或复制。
3. [设置开关](https://github.com/oZlUche/packsoudc/blob/06ca6380d/ui/game/settings_screen.gd#L107-L122)仅开发区显示。[结算](https://github.com/oZlUche/packsoudc/blob/06ca6380d/core/run/game_flow.gd#L2252-L2257)按当前开关跳过旧记录收尾，但局外仍入账。[放置](https://github.com/oZlUche/packsoudc/blob/06ca6380d/core/run/p06/recovery.gd#L83-L100)只认 waiting。
4. 请修复线与一线协调，确保已启动的追索在结算时有确定归属。覆盖未取、已取、托付后开关切换、撤离与战败、旧 active 残留及重复读档。不得重复扣次或重发原件。归属不明的旧档交主线裁决，不直接补物。全程关闭不能新建试验行囊。
