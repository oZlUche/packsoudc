# QA-Rebuild-Trail · 无效扣次记录仍获重建资格

**修复分支定向通过。** a761afec4 非法扣次凭据拒绝，合法三键允许。实际处置后的错误到期另见 [Identity](../未解决区/QA-Recovery-Identity.md)。 [复测与账目](../../../reports/testing/2026-12-15-qa-recovery-normal.md)

以下为历史交接。

**待修复，仅异常档资格。** [一线交接](https://github.com/oZlUche/packsoudc/pull/1418#issuecomment-7739319215) · [修复线安排](https://github.com/oZlUche/packsoudc/pull/1428#issuecomment-7739323720) · [复测证据](../../../reports/testing/2026-12-15-qa-rebuild-trail.md)。与一线确认同文件负责人后接，存疑键交易维持暂停。

1. e0fc7c49bc4b4e422b63ed7632abe84ac821f175，按 tests/run/test_p06_rebuild.gd 的 _expired 生成 bengshan 到期登记，次数三、余零、无进行中、无占用。只改 charged_runs 为 ["a","a","a"]、["","",""] 或 [1,2,3]。写入局外档，重新建立流程读盘，执行 snapshot 与 evaluate。
2. 依据不全应为 unconfirmed，拒绝重建。三组实际全为 expired 和 eligible。不同三键正常，两键被拒。未证明正常游戏会生成损坏记录，也未执行重建交易。
3. [loss_state](https://github.com/oZlUche/packsoudc/blob/e0fc7c49b/core/run/p06/rebuild.gd#L126-L138) 只按数组长度核次数。请核对不同、非空、有效的远征键，避免只按数量放行。当前行囊及 lost_book 均补存读对照，非法记录不得写账或取得资格，合法到期、已取回和已重建维持原规则。交 PR、SHA 和正反例后继续下一单。
