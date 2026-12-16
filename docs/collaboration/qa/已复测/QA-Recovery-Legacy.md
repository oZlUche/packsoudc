# QA-Recovery-Legacy · 完整旧试验行囊升级后占用且无法落图

**修复分支定向通过。** 852c2e87e 完整胸甲可取，缺编号、空坐标、数组序号、错来源键、数组状态均 closed，未新增扣次。 [复测与账目](../../../reports/testing/2026-12-15-qa-recovery-normal.md)

以下为历史交接。

**b77c2b056 复测退回。** [交接](https://github.com/oZlUche/packsoudc/pull/1428#issuecomment-7739290506)。原空坐标、缺 uid、状态数组已拦住。沿原步骤只改 item.seq=[]，读档和抵达均在 item_instance.gd:311 转整数失败，仍扣一次却没有实物。另保持 uid=10 和 run_id=old_run，仅将 key 改为 other_run#000010 仍可取。lost_pack.gd 的 item_why 只核对键后缀，未校验 seq。请按兼容格式验证解析所需字段及完整来源键，旧新格式均补负例，保留合法默认值。拒绝时不迁移、不扣次、不发物、无脚本错误。仅构造损坏记录。 · [复测证据](../../../reports/testing/2026-12-15-qa-rebuild-trail.md)

以下为历史记录。

**本轮 复测退回，仅残损试验档** [#1428](https://github.com/oZlUche/packsoudc/pull/1428#issuecomment-7739058912) 34f27f676 · [复测报告](../../../reports/testing/2026-12-15-qa-recovery-fix.md)。下文为原始交接。

已确认，待 Claude 修复线程认领。[交接 #1413](https://github.com/oZlUche/packsoudc/pull/1413#issuecomment-7737209554) · [设计](../../推进/发布/P06-4.md) · [证据](../../../reports/testing/evidence/2026-12-15-qa-recovery/legacy.txt)。仅限有旧版行囊的试验档，暂停相关原件的最终放行与重建。

1. e123155b5 种子 1 从仓库带入 plate_cuirass，战败产生完整 active、chances=3 记录。退出，4fcc59b56 同目录载入，同章同种子再出发。战败重载后再进一次。
2. 应迁为 waiting、保留键及原件，首次成功放置才扣一次。实际两次 closed，均无落点，中途战败为 pending，仍占用唯一行囊。未证明原始数据被删除。
3. [normalize](https://github.com/oZlUche/packsoudc/blob/4fcc59b56/core/run/p06/lost_pack.gd#L122-L152) 对缺字段记录原样保留，[place](https://github.com/oZlUche/packsoudc/blob/4fcc59b56/core/run/p06/recovery.gd#L117-L135) 拒绝。仅迁移完整合法的旧结构一次。验证机会、属性、键不丢，落点和扣次重载幂等，已有窗口不重置，空档不发物，残损档不放行。见[方法与对照](../../../reports/testing/2026-12-15-qa-recovery.md)。修复 PR、SHA、复测待补。

## 复测退回 · 原件内部字段

用 test_qa_recovery._legacy 的完整旧记录，只改 item.origin 为 []。保存局外记录再读，种子 1 同章出发并抵达。实际 waiting 3 → active 2，无原件。读取和抵达都在 item_instance.gd:310 越界。另删 item.uid 仍能领取，未证明重复领取。完整对照正常。

lost_pack.gd:125–150、165–180 只检查外层字段、定义等，迁移后才解析原件。请在迁移和放置前检查原件结构与键的对应关系，补两条负例。损坏记录须保留、不放置、不扣次、无脚本错误，完整旧档仍只迁一次。未见正常游玩自行生成这种坏档。
