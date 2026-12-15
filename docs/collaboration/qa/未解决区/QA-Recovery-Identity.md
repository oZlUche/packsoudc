# QA-Recovery-Identity · 追索原件与旧记录

**待补验。** [P06-4](https://github.com/oZlUche/packsoudc/pull/1413) 代码 `9d505ca00bd128a43eb105357b6a12e722fa5fdf`。以下为静态风险及未覆盖路线，尚未证实正常游玩会重复获利或丢件。与 [QA-Loss-Conflict](QA-Loss-Conflict.md) 的同编号异常结算分开。排查 Codex 核实，确认问题后由修复线程处理并在本单复测。

1. **试验档升级。** 从 [3 的记录](https://github.com/oZlUche/packsoudc/blob/e123155b5/core/run/p06/lost_pack.gd) 生成完整旧版 active 记录，带 chances 但无三个窗口字段。4 的 [FIELDS 和 normalize](https://github.com/oZlUche/packsoudc/blob/9d505ca00/core/run/p06/lost_pack.gd#L120-L152) 对缺字段原样保留，[place](https://github.com/oZlUche/packsoudc/blob/9d505ca00/core/run/p06/recovery.gd#L120-L132) 要求合法 waiting。核对是否存在无法落图又持续占用的记录。完整旧格式应只迁移一次、保留原件键与初始次数。同章首次放置才扣次。以无行囊的普通旧档、已有新窗口、残损记录为对照。残损不得重置次数或据此重建。
2. **成功拾回后再次处置。** [settle](https://github.com/oZlUche/packsoudc/blob/9d505ca00/core/run/p06/recovery.gd#L196-L216) 按结算时能否找到带标识且不在地面的实例推断拾取。用真实带入装备和唯一编号，对照满包未取、腾位成功、拾回再放下、允许出售时卖给局内商人及下一次战败。核对保存重读、收益、旧键、下一章和下一次同章放置。成功取走后旧键不可复活，后续行为走普通物品规则，新遗失只能有新键。若操作不可达，注明限制，不把构造状态算实机缺陷。
3. **边界补验。** 选图、同趟再进、出发保存失败重启，核对次数和原件的唯一归属。区分当前候选与接入 [4B 复测版](https://github.com/oZlUche/packsoudc/pull/1417)后的增量。只暂停存疑原件的交付与重建，不阻塞提示或其他机制开发。

[主线已测范围](../../../reports/testing/2026-12-15-p06-recovery-eligibility.md) · 后续请在此记录 SHA、可达性、前后账目、结果与修复 PR。
