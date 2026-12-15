# QA-Recovery-Identity · 追索原件与旧记录

**严重，已复现，待 Claude 修复线程认领。** [#1413 三局账目](https://github.com/oZlUche/packsoudc/pull/1413#issuecomment-7737248194) · [原始证据](../../../reports/testing/evidence/2026-12-15-qa-recovery/triple.txt) · [方法及对照](../../../reports/testing/2026-12-15-qa-recovery.md)。暂停拾回后再次处置涉及的追索与重建放行。旧版字段迁移独立交 [Legacy](QA-Recovery-Legacy.md)。

1. collab/p06-4-recovery 4fcc59b56，种子 1 从仓库带入一件 armor_piercer，战败生成一份行囊。后续同档每趟新进程，种子 1005 进 free_mode，走到追索点，成功移入背包，到商店 37 单件卖出，离店存读，从免费点 22 撤离并入库。重复至第三趟。
2. 预期首次成功拾回终止旧键，卖出后不再出现。实际三次同键均能取回，成交各 45 金，重读余额各 125，撤离后累计 125、250、375。三次均返回 left，末次错误过期。另测取后放回地面再败，同键重现。
3. [settle](https://github.com/oZlUche/packsoudc/blob/4fcc59b56/core/run/p06/recovery.gd#L165-L216) 仅按结算时是否还持有带标识实物判断。请在首次成功取走时持久记录归属变化，与物品移动一并保存或回滚。满包失败不得消耗拾回权。卖出、落地、托付、撤离、重载都不得恢复旧键或产生错误重建资格。再次战败符合条件时只允许新键。验证三局最多兑现一次，修复 PR、SHA、复测待补。

## 原始交接

**原始核查任务。** [P06-4](https://github.com/oZlUche/packsoudc/pull/1413) 代码 `9d505ca00bd128a43eb105357b6a12e722fa5fdf`。以下为静态风险及未覆盖路线，尚未证实正常游玩会重复获利或丢件。与 [QA-Loss-Conflict](QA-Loss-Conflict.md) 的同编号异常结算分开。排查 Codex 核实，确认问题后由修复线程处理并在本单复测。

1. **试验档升级。** 从 [3 的记录](https://github.com/oZlUche/packsoudc/blob/e123155b5/core/run/p06/lost_pack.gd) 生成完整旧版 active 记录，带 chances 但无三个窗口字段。4 的 [FIELDS 和 normalize](https://github.com/oZlUche/packsoudc/blob/9d505ca00/core/run/p06/lost_pack.gd#L120-L152) 对缺字段原样保留，[place](https://github.com/oZlUche/packsoudc/blob/9d505ca00/core/run/p06/recovery.gd#L120-L132) 要求合法 waiting。核对是否存在无法落图又持续占用的记录。完整旧格式应只迁移一次、保留原件键与初始次数。同章首次放置才扣次。以无行囊的普通旧档、已有新窗口、残损记录为对照。残损不得重置次数或据此重建。
2. **成功拾回后再次处置。** [settle](https://github.com/oZlUche/packsoudc/blob/9d505ca00/core/run/p06/recovery.gd#L196-L216) 按结算时能否找到带标识且不在地面的实例推断拾取。用真实带入装备和唯一编号，对照满包未取、腾位成功、拾回再放下、允许出售时卖给局内商人及下一次战败。核对保存重读、收益、旧键、下一章和下一次同章放置。成功取走后旧键不可复活，后续行为走普通物品规则，新遗失只能有新键。若操作不可达，注明限制，不把构造状态算实机缺陷。
3. **边界补验。** 选图、同趟再进、出发保存失败重启，核对次数和原件的唯一归属。区分当前候选与接入 [4B 复测版](https://github.com/oZlUche/packsoudc/pull/1417)后的增量。只暂停存疑原件的交付与重建，不阻塞提示或其他机制开发。

[主线已测范围](../../../reports/testing/2026-12-15-p06-recovery-eligibility.md) · 后续请在此记录 SHA、可达性、前后账目、结果与修复 PR。
