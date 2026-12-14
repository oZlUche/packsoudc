# QA-Purple-Coverage · 撤单与逐件扣料证据

P05-3 B5，待核查与补测。对应 [#1354](https://github.com/oZlUche/packsoudc/pull/1354) 的 [4db94d94d](https://github.com/oZlUche/packsoudc/blob/4db94d94d/tests/run/test_p05_purple.gd)。当前确认的是测试覆盖缺口，未认定游戏有错。仅影响相关证据放行。随紫档合批，不等本单逐件签字。

- `run_marks` 和 `run_certify` 直接调用成交回调。请排查线核对真实商店把本趟新发现的原件挂卖后，成交前撤单、携原件撤离仍能认证。对照卖出成交再买回，不能认证。记录 UID、来源、交易结果及结算，区分撤单和原价买回。
- [run_route](https://github.com/oZlUche/packsoudc/blob/4db94d94d/tests/run/test_p05_purple.gd#L334-L357) 逐笔比较尘制余额，全真料、混料检查了计划和提交，最后以三件中至少一件有词条作判断。若词条错给混料或扣错材料，现有汇总仍可能通过。按新验证方式核对三种提交前后的资金、尘、材料 UID 与数量差及各次新增成品。全真料送初始词条，含尘不送，原件保持不变。
- 排查 Codex 先核对同版已有证据，缺哪项请 Claude 在合批自动化里补哪项，按新 SHA 复核。旧断言在等价覆盖确认前保留。无需重跑三次探索。
