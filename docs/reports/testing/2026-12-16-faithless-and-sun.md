# P07 · 无信者实局选牌与求饶、日神借明演练

2026-12-16 · 主 Codex 独立定向验收 · [交接决定](../../collaboration/推进/acceptance.md#sun-and-faithless)

| 候选与被测版本 | 独立运行 | 结论 |
|---|---|---|
| [L1-04 #1534](https://github.com/oZlUche/packsoudc/pull/1534) [`d4cfdcd8c2863d07e6b6aebfd92827c49f636ab8`](https://github.com/oZlUche/packsoudc/commit/d4cfdcd8c2863d07e6b6aebfd92827c49f636ab8) | 核心 81、场景 37，共 118 项，退出 0 | 两张牌选取和受控成交主路径成立，默认关闭与确认边界未放行 |
| [L2-02 #1538](https://github.com/oZlUche/packsoudc/pull/1538) [`7b1ec6ed6dce8e96193b0f4c6987fccc8d4f45b4`](https://github.com/oZlUche/packsoudc/commit/7b1ec6ed6dce8e96193b0f4c6987fccc8d4f45b4) | 核心 297、界面 515，共 812 项，退出 0 | 演练与判定可供 L1-05 接用，未验实战分支 |

核对各自相对 1J `9c4e7170c` 的差异。独立导出两个版本、隔离用户目录，使用仓库已有套件，未拼接分支。Godot 4.7.1.stable.official.a13da4feb，Linux，Xvfb、OpenGL 3、Mesa llvmpipe。分别运行 `bash tools/test.sh --focus /test_p07_faithless_run` 和 `bash tools/test.sh --focus /test_p07_sun_carry`，均命中两个套件，脚本错误与运行器非预期错误统计均为 0。退出诊断另列。

## 无信者

- **A1**　[场景](https://github.com/oZlUche/packsoudc/blob/d4cfdcd8c2863d07e6b6aebfd92827c49f636ab8/tests/ui/test_p07_faithless_run_flow.gd)预置万神院已抵达，调用出发页选择方法，以种子 38 出征，受控升级走过普通位，6 级取谈判、12 级取讨个价。对照未明确选择只出通用牌。[核心](https://github.com/oZlUche/packsoudc/blob/d4cfdcd8c2863d07e6b6aebfd92827c49f636ab8/tests/run/test_p07_faithless_run.gd)核反向顺序、连升和跳过。原价 100、估值 40 的纯报价按无牌、谈判、讨价、合用分别补 60、40、20、0。四路支付另用设定报价 100 和道具真实估价，核钱包、去向、扣次与休息补次。未走完整下一战。
- **A2 部分**　实测旧快照直接传入支付接口会被拒绝、重复确认无新成交。读回断言核对选牌、合并报价和事件号，不能证明第二笔损失和战败原因保存完整。界面显示后状态变化、跨趟同号、过章、碎损及全组合未独立覆盖。
- **A3**　原价 30、估值 18 时谈判多抵 7，讨价实际省 5。两件 18 时省 0。场景另验换物足额自动关、取回不自动再开。大字画面实见原价 30、刀 3、谈判 1、讨价 12、尚欠 14、偷袭 3 → 2。画面为预览，支付由场景测试另验。
- **转检验**　[QA-Faithless-Choice](../../collaboration/qa/未解决区/QA-Faithless-Choice.md) 与 [QA-Ransom-Save-More](../../collaboration/qa/未解决区/QA-Ransom-Save-More.md)。引用修复线 [#1541](https://github.com/oZlUche/packsoudc/pull/1541)，未替排查线复测 #1530 或 #1541。

## 日神

- [接口记录](https://github.com/oZlUche/packsoudc/blob/7b1ec6ed6dce8e96193b0f4c6987fccc8d4f45b4/docs/collaboration/推进/工作中/claude-2/P07-L2-02.md)首交 `86915c24e` 至本轮版本的 core 无差异。新增演练和取消测试一并跑过。双语重放各 13 步，均为 `REPLAY OK`，差异 0。
- **A1**　双件交替样本中，白昼 40 与夜击 80，基础昼增量 15%。原路 46 / 80，借明 40 / 86。中文大字演练中两路总计同为 808，白昼合计少打 18，夜间实际多打 18。单次差额 6 与整场差额分开。核对短战失效、防护后实际影响。
- **A2 演练范围**　[定向套件](https://github.com/oZlUche/packsoudc/blob/7b1ec6ed6dce8e96193b0f4c6987fccc8d4f45b4/tests/run/test_p07_sun_carry.gd)覆盖非指定件先出手、失效、相位拒绝、取消后恢复资格、隔离与实际效果。战斗样本不证明真实出征和跨局发现写回。[#1540](https://github.com/oZlUche/packsoudc/pull/1540) 本轮只见认领，下一步同种子对照实战兑现与失效。

## 自动图形与限制

在两份候选根目录分别运行以下命令，GODOT 指向上述版本，lang 分别取 zh 与 en，out 为独立输出目录。四次退出均为 0。无信者每语 6 张，日神每语 12 张，抽看中文选牌、中英文天平、中文双件对照。共享截图目录未挂载，本轮临时图未归档。[开发方大字画面](https://github.com/oZlUche/packsoudc/blob/d4cfdcd8c2863d07e6b6aebfd92827c49f636ab8/docs/reports/testing/evidence/2026-12-16-p07-l1-04/p07_faithless_en_large_6_haggle_on.jpg)仅供对照。

```bash
PACKSDC_TEXT_SIZE=large "$GODOT" --path . --audio-driver Dummy --rendering-driver opengl3 --script res://tools/p07/p07_faithless_run_shot.gd -- "$out" "$lang"
PACKSDC_TEXT_SIZE=large "$GODOT" --path . --audio-driver Dummy --rendering-driver opengl3 --script res://tools/p07/p07_sun_carry.gd -- --replay --shot="$out" --lang="$lang"
```

虚拟显示提示 V-Sync 不支持。无信者定向退出另报 5137 个资源仍被占用，自动图形退出有 ObjectDB、RenderingServer 和纹理释放日志，归因待查。未发现需另列的预期负例报错。未做中小字号重跑、完整鼠标走查、整阶段回归、真人或实机验证。仅供开发交接。
