# QA-Earth-Convert · 1J 改信补选边界

待补验，尚无已证实的游戏缺陷。对应 [#1483](https://github.com/oZlUche/packsoudc/pull/1483) 代码 `9c4e7170cb2193e2dd7a57ffcfd9afe46a9cef9d`。[主线重放与命令](../../../reports/testing/2026-12-15-earth-convert.md) · [二线未覆盖项](https://github.com/oZlUche/packsoudc/blob/ccac31ca0/docs/collaboration/推进/工作中/claude-2/P07-1J.md)。

双向演练每批均发三张，锁定仅走出生点。请检验线用可达样本核对以下差异，记录种子、真实接口返回、确认前后状态及退出码。若规则不可达，给出条件与依据。仅限制对应边界的验收。

- 触发甄选 seed 与候选不足，逐批比对 current_pick、offer 和窗口。按实际余量和回退处理，不虚补、不吞普通待选、不多耗随机数。
- 商店桌上有物品时改信，核对真实拒绝原因、原物归属和次数均不变，解除后恢复合法操作。
- 蛮神转大地首选路线已选到 god_earth_dig，未走后续挖掘。核对副本的可操作范围、退出和重练不把物品或后续效果带回原局。正式入口未提供的部分留合流时核对。

由修复线程补必要样本，排查 Codex 独立验证。沿用此单，发现缺陷按检验区约定处理。
