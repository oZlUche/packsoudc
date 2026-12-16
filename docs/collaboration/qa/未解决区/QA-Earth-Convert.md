# QA-Earth-Convert · 1J 改信补选边界

待补验，尚无已证实的游戏缺陷。对应 [#1483](https://github.com/oZlUche/packsoudc/pull/1483) 代码 `9c4e7170cb2193e2dd7a57ffcfd9afe46a9cef9d`。[主线重放与命令](../../../reports/testing/2026-12-15-earth-convert.md) · [二线未覆盖项](https://github.com/oZlUche/packsoudc/blob/ccac31ca0/docs/collaboration/推进/工作中/claude-2/P07-1J.md)。

双向演练每批均发三张，锁定仅走出生点。请检验线用可达样本核对以下差异，记录种子、真实接口返回、确认前后状态及退出码。若规则不可达，给出条件与依据。仅限制对应边界的验收。

- 触发甄选 seed 与候选不足，逐批比对 current_pick、offer 和窗口。按实际余量和回退处理，不虚补、不吞普通待选、不多耗随机数。
- 商店桌上有物品时改信，核对真实拒绝原因、原物归属和次数均不变，解除后恢复合法操作。
- 蛮神转大地首选路线已选到 god_earth_dig，未走后续挖掘。核对副本的可操作范围、退出和重练不把物品或后续效果带回原局。正式入口未提供的部分留合流时核对。

由修复线程补必要样本，排查 Codex 独立验证。沿用此单，发现缺陷按检验区约定处理。

## 追加 1N 神坛 · 2026-12-15

[主线实测](../../../reports/testing/2026-12-15-earth-altar-preview.md) · [#1505](https://github.com/oZlUche/packsoudc/pull/1505) `bdb61f683` · [显示裁定](../../推进/acceptance.md#altar-review)。正常确认和经验变更后的拒绝已核。请沿用本单，按下列范围交独立修复和复测。

- **旧确认。** [look 和 still_valid](https://github.com/oZlUche/packsoudc/blob/bdb61f683/ui/game/p07_altar_preview.gd#L151-L174) 都用打开时的节点号。[状态摘要](https://github.com/oZlUche/packsoudc/blob/bdb61f683/core/run/faith/p07_earth_convert.gd#L229-L242) 记录已用神坛，未包含当前节点。[签名测试](https://github.com/oZlUche/packsoudc/blob/bdb61f683/tests/run/test_p07_altar_preview.gd) 显式传入另一个编号。请区分实际可达与构造，核对神坛切换、离页、读档、换槽及重复确认时旧回调不能提交，不能存档或扣次。未证实玩家能绕过确认。
- **件数与文案。** [统计来源](https://github.com/oZlUche/packsoudc/blob/bdb61f683/core/run/run_state.gd#L1703-L1712) 包含棋盘、储存区和保险区，当前把合计写成背包件数。按裁定改成保留物品总数，分别放入不同区域实物核对，不漏报失效效果。英文补选用玩家可读的类别，避免 “1 base picks”。
- **确认可见性。** [英文大号图](https://github.com/oZlUche/packsoudc/blob/bdb61f683/docs/reports/testing/evidence/2026-12-15-p07-1n-altar-preview/p07_1n_en_large_2_preview.jpg) 初始可见确认键，限一次的提示已滚到首屏外。让不可逆提示始终与确认同屏，长清单仍能滚动。补真实点击、焦点还原、无焦点取消、同一局自然进入及确认前切目标。观察工具遗留的出生点提示是否在正常流程出现。

## 1S · 2026-12-16

[#1518](https://github.com/oZlUche/packsoudc/pull/1518) `e99b51927` · [主线实测](../../../reports/testing/2026-12-16-earth-run.md)。[中文大号预览](https://github.com/oZlUche/packsoudc/blob/e99b51927a662ff51bc5b4f6dbc8a13847262603/docs/reports/testing/evidence/2026-12-15-p07-1s-earth-run/p07_1s_zh_large_1_preview.jpg) 两行分担说明出现，确认可见而限次提示不在首屏。沿用原条目核对。按[措辞裁定](../../推进/acceptance.md#earth-run)区分本趟生效与已发现。补验预览后状态变动须重看、已发现未启用、未发现、偏好关和改信质变补选。
