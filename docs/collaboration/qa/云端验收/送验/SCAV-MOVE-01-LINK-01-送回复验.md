# SCAV-MOVE-01 × LINK-01 提前送回复验

沿 [原复现 #3769](https://github.com/oZlUche/packsoudc/pull/3769)、[独验草稿 #3771](https://github.com/oZlUche/packsoudc/pull/3771) 和原交件 #3258、#3278。

- [候选 #3772](https://github.com/oZlUche/packsoudc/pull/3772)，目标 main，基线 `c3c34a6d2928ad240705b4d495659ff695e85e36`，完整头 `15e6e7ad4a704c55fcad9617e31ceb3cf64bf85d`。写域为 `core/run/linked_trip.gd` 与 `tests/run/test_link_01.gd`。
- 复验主路径：拾荒者持拆东补西，先移入普通词条。经「接着走」把装备提前送回营。局外档只保留原词条，并且入仓一次。另一局留在身上，连图读档仍有临时词条，普通撤离后清除。
- 重复续玩对照同趟身份、送回物只在仓库而不在第二图棋盘或地面、送回取消或保存失败不清掉仍随身物品的临时词条。
- 开发自测 569 项通过。[复现与结果](../../../../reports/testing/2026-12-30-cloud-scav-move-send.md#正式候选复验)。旧档已经入仓的残留不在本次写域，独验与正式合入均待续。
