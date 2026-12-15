# P06-1 共用托付与 P06-4A 追索落点 · 开发中核心核验

2026-12-15 · 主 Codex · [任务卡](../../collaboration/推进/发布/README.md) · [交接决定](../../collaboration/推进/acceptance.md)

**结论**　两种入口共用托付格的正常路线可供 P06-2 接续。落点模块可供 P06-4 接入。保留两项局部限制，不放行整个 P06。检查两条候选相对 `1c3bd43ef` 的差异，各自从对应提交导出到隔离目录，分开 HOME、TMPDIR 和导入缓存，未合流。使用 Godot `4.7.1.stable.official.a13da4feb`，下列命令的 GODOT 环境变量指向该版本。

| 候选 | 主线独立运行 | 命中与结果 |
|---|---|---|
| [#1394](https://github.com/oZlUche/packsoudc/pull/1394) [78a9468ad](https://github.com/oZlUche/packsoudc/commit/78a9468ad20a24db0676e73c5097084515d1fd26) | `bash tools/test.sh --related test_p06_entrust /test_safe.gd` | [托付 78、界面 70、原托付 69](evidence/2026-12-15-p06-entrust-location/entrust.json)，217 项断言，退出 0 |
| [#1399](https://github.com/oZlUche/packsoudc/pull/1399) [40f694e3a](https://github.com/oZlUche/packsoudc/commit/40f694e3ae0871608d5b155af4563dfb208a9a1b) | `bash tools/test.sh --focus test_p06_recovery_location` | [选择 80、拒绝 140、纯函数 6](evidence/2026-12-15-p06-entrust-location/location.json)，226 项断言，退出 0 |

## 实测

- **C1、C2 与部分 C9～C11**　种子 1，启用试验并装备信使背囊。测试辅助方法定位至免费撤离点交甲，切到非撤离点远程交乙，反序再跑。触发战败后甲乙均为 `entrusted`，各入账一次，丙为 `lost`。共用 3×3 格已占 2×2 时，第二件 2×2 虽有五格空位仍拒绝，1×1 可放。普通草稿、来源移动等拒绝用例不记次。故意指定不可写存档路径时整笔回滚，恢复路径后可送。换包和存读不恢复余次，旧档无次数字段时保留原封存。
- **自动图形核对**　界面套件检查中英三档字号。另在 Xvfb 用 `PACKSDC_TEXT_SIZE=medium xvfb-run -a -s "-screen 0 1920x1200x24" "$GODOT" --path . --rendering-driver opengl3 --audio-driver Dummy --script res://tools/p06/entrust_shot.gd -- "$TMPDIR/shots" zh`，英文改用 large 和 en。两次有效运行各六帧，退出 0。核看两组预览、取消、确认画面。普通已交 1 件占 3 格，伤药预览绿框，取消仍余 1 次，送出后 2 件占 4 格、余 0 次并禁用。共享截图目录未挂载，保留[最终截图校验值](evidence/2026-12-15-p06-entrust-location/screens.sha256)，图片未入库。
- **C6 仅选点**　代码只读调用方提供的快照。遗失危险度 1，剔除不可达 2 和不可放 3，等差按整数 ID 选 7，反序和轮换不变。移除 7、10 后，差值上限 1 选 4，上限 0 无落点。另验异章、空集、重复 ID、输入不变和种子 6041 下全局随机序列不变。

## 限制与交接

- **引用检验线**　[#1394 跨档旧确认](https://github.com/oZlUche/packsoudc/pull/1394#issuecomment-7733033812)与[试验配发及切档补证](https://github.com/oZlUche/packsoudc/pull/1394#issuecomment-7733086885)分别交 [QA-Entrust-Session](../../collaboration/qa/未解决区/QA-Entrust-Session.md)、[QA-Entrust-Gift](../../collaboration/qa/未解决区/QA-Entrust-Gift.md)。主线核对了确认键字段与配发来源，未重跑检验线复现。跨档界面可达性未证实，配发问题限试验开启。
- **运行日志**　两组定向套件均无跳过、套件内缺口、脚本错误或工具判定的非预期错误。托付退出时仍报 ObjectDB 和资源清理，图形进程退出时报 GL、RID 等释放提示。首轮中文截图与导入重叠，缺贴图，弃用。导入后独立重跑中文，与英文均无贴图加载失败或脚本错误。
- **未验证**　真实地图寻路、落点持久化、领取到期、牺牲匣组合、阶段完整回归和最终候选放行均不在本次范围。真人体验与实机留待统一验证。按[发布约定](../../collaboration/推进/发布/README.md)交代码与简报，检验线另行复测。
