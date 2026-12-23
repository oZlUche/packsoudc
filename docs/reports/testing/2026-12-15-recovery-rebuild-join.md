# P06-4 与 P06-5 · 追索接入重建资格

2026-12-15 · 主 Codex 独立核验 [#1418](https://github.com/oZlUche/packsoudc/pull/1418) [06ca6380d16c00bba140061d377e48c1dcefc6d0](https://github.com/oZlUche/packsoudc/commit/06ca6380d16c00bba140061d377e48c1dcefc6d0)。**正常追索和只读资格说明通过本次开发交接。** 未放行交易或阶段合并。

## 核对范围

[追索简报](https://github.com/oZlUche/packsoudc/blob/ddfe1b96c/docs/collaboration/推进/2026-12-15-claude-1-P06-4-recovery.md)在已测 `81de694e5` 后只补交文档和证据。`06ca6380d` 将其引入 [5A 接入版](https://github.com/oZlUche/packsoudc/blob/48aa5d950/docs/collaboration/推进/2026-12-15-claude-1-P06-5-rebuild.md)。对照两父版，追索模块和流程测试随 4 进入 5，共用文案表保留 5 的资格说明。沿用[上一轮线索渲染](2026-12-15-recovery-hints.md)，本次只跑合流后的两组流程。

Linux，Godot `4.7.1.stable.official.a13da4feb`。按上述 SHA 导出项目，隔离 HOME、XDG 与临时目录，复用资源缓存后重新导入。

```sh
godot --headless --path . --import
godot --headless --path . --script res://tests/run_tests.gd -- /test_p06_recovery.gd /test_p06_rebuild.gd
```

导入和测试退出码均为 0。两套件 115 项断言通过，所选范围跳过 0、未覆盖 0。

- [追索 71 项](https://github.com/oZlUche/packsoudc/blob/06ca6380d/tests/run/test_p06_recovery.gd)。同章落图、读档不重复扣次、无落点保留机会、拾取后撤离或再败、留地及末次未取均符合当前正常流程。穿信使背囊取件，远程托付后触发战败，结算显示已托付，局外多一件。地面提示应提醒带出，不能把撤离写成唯一办法。
- [重建 44 项](https://github.com/oZlUche/packsoudc/blob/06ca6380d/tests/run/test_p06_rebuild.gd)。遗失登记后把余次设为一，再出发并到点，余零时仍为局内占用。拾取并强制撤离后为仓库占用。旧登记和新遗失同存，序列化往返一致，查询不写账。空快照、旧档缺依据与未知状态按预期拒绝。待领通过手动移入，空占用到期和旧登记用构造数据，不能证明仓满待领或真实付款发货。
- [引用检验线同版结果](2026-12-15-qa-recovery-switch.md)。试验全程开启，三趟未取后旧件到期归档一次，新件可独立登记。中途关闭试验续局存在 [QA-Recovery-Switch](../../collaboration/qa/未解决区/QA-Recovery-Switch.md)。处置后资格仍受 [QA-Recovery-Identity](../../collaboration/qa/未解决区/QA-Recovery-Identity.md) 限制。[QA-Rebuild-Integration](../../collaboration/qa/未解决区/QA-Rebuild-Integration.md) 接续未测范围。
- 退出时报告 63,239 个 ObjectDB 实例及 4,266 个资源残留，未见脚本错误。未认定为游戏内泄漏。未复测修复候选、未重跑图形或全量。真人和实机另排。
