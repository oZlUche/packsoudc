# QA-Rebuild-Integration · 资格模块接入后的测试与流程覆盖

**e0fc7c49b 已接入。** 原两条缺模块断言冲突消失，两个套件 182 项通过。仍待真实待领、末次到期、缺模块隔离负例与跨局对照。异常扣次凭据另交 [Trail](QA-Rebuild-Trail.md)。 · [复测证据](../../../reports/testing/2026-12-15-qa-rebuild-trail.md)

以下为历史记录。

**组合已复现，待修复线程协调接入版本。** [#1418](https://github.com/oZlUche/packsoudc/pull/1418) `6b01b44b6cf584b86fb74c3614756e1a7e6ebb06` 单独 17 项退出 0。仅加入 [#1414](https://github.com/oZlUche/packsoudc/pull/1414) `57c011f45a417256151fb6729cca3cf2311d5620` 的模块、专属测试与 UID，再跑同一套件，2/17 失败，退出 1。[复现步骤与范围](../../../reports/testing/2026-12-15-p07-discovery.md)。原分支尚未正式引入模块，不认定正式游戏交易出错。

- [第 35 与 95 行](https://github.com/oZlUche/packsoudc/blob/6b01b44b6/tests/run/test_p06_rebuild.gd#L35-L95) 固定要求 module_missing。实际空输入得到 invalid 且拒绝，构造的空占用到期快照得到 eligible。按正式接入版验证真实判定与拒绝原因，保留模块缺失时安全拒绝的隔离负例。不要让同一断言同时接受缺模块和已接通，不以删除检查过关。
- 待领由手动挪入数组构造，到期由清待领并改 recovered 为 expired 构造。保留单元快照，补真实仓满待领、末趟未取离章、取回后卖出、后续新遗失和存读对照。接入时核对同一登记键、可信损失凭据、扫描完整性及变更前后不写账。[原件异常](QA-Recovery-Identity.md)和[旧档](QA-Recovery-Legacy.md)沿原单，不在此重复修。只凭错误过期或可读记录不足以放行交易。
- 一线按原卡引入 5A，修复线程在同一接入版本处理测试增量，先查是否已覆盖，勿与一线同时改同一文件。排查 Codex 独立复测，记录接入 SHA、用例、退出码与缺口。只限制接入版验收，交易仍待自身前置。

## 06ca6380d 追加验证

[存读对照](../../../reports/testing/2026-12-15-qa-recovery-switch.md)。三次同章未拾取，末次战败同时选中胸甲。重读后旧刹那键只归档一次、eligible，新键独立，下一趟仍一致。真实仓满待领、处置后合流及缺模块隔离等仍待补。
