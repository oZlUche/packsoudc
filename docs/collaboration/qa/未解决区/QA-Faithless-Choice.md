# QA-Faithless-Choice · 足额后仍可消耗偷袭

2026-12-16 · 待修订与补验 · P07-1T [#1519](https://github.com/oZlUche/packsoudc/pull/1519) `623894f380bc345ffced5a423563577c048fa19d` · [开发记录](https://github.com/oZlUche/packsoudc/blob/004c22148426888cc419fe9b1bec9f70240ea44d/docs/collaboration/推进/工作中/claude-2/P07-1T.md) · [裁定](../../推进/acceptance.md#faithless-choice) · [主线实测](../../../reports/testing/2026-12-16-faithless-choice-and-earth-avoid.md)

## 证据与影响

[报价表](https://github.com/oZlUche/packsoudc/blob/004c22148426888cc419fe9b1bec9f70240ea44d/docs/collaboration/推进/工作中/claude-2/P07-1T-evidence/table.md) 在原价 30、两件各 18 时，关开讨价都应付 0。主线重新生成一致。[演练判定和支付](https://github.com/oZlUche/packsoudc/blob/623894f380bc345ffced5a423563577c048fa19d/core/run/faith/p07_faithless_choice.gd#L614-L682) 没按实际差额阻止开启，名义抵价为正时成交仍减一次。开发方提出，主线已核表和代码，双件 UI 成交由检验线复现。限本演练及其复用路径，未证实正式游戏损失。

## 请修复线程与排查 Codex 接手

1. 两牌在手、有剩余偷袭，原价 30。放陶俑 18，谈判多抵 7，应付 5，主动讨价后 0，允许成交只扣一次，明确只省 5。加细毛皮 18 时已足额，即使先开讨价也应自动关并提示；再拿回一件要手动重开。无谈判且托盘足额、谈判后刚好足额、比例取整为零也不能白扣。保留理论比较值，检查实际支付与资源。
2. 覆盖读档带旧开关、换物、取消、拒绝、旧回调、同价先后与重放、次数变化。交 UI 操作前后、钱包、物品、余次和事件身份。避免改到开发分支，由独立修复线交可复用版本给 L1-04。
3. [英文大号第 13 帧](https://github.com/oZlUche/packsoudc/blob/004c22148426888cc419fe9b1bec9f70240ea44d/docs/collaboration/推进/工作中/claude-2/P07-1T-evidence/p07_1t_en_large_13_haggle_on.jpg) 首屏付钱键只露上沿。补滚动、焦点、实际点击、已选深色托盘件可读性与已有档隔离。01S4 正式名「佯退」，字表缺「佯」，演练暂用「假退」。正式展示前核对字体、双语与原 ID，缺字按既有字体流程处理。真人实机另列。

## 2026-12-16 · 修复交件与共享窗口

[#1530](https://github.com/oZlUche/packsoudc/pull/1530) `9fbddaa9e` · [修复简报](https://github.com/oZlUche/packsoudc/blob/45ce2b024a760ec308d871a7125cd4964df37ef5/docs/collaboration/推进/2026-12-16-claude-QA-Faithless-Choice.md) · [主线裁定](../../推进/acceptance.md#scout-block)。排查线接原问题复测。主线只确认设计和文件兼容性，未验返修。

- 修复方报告中文中号左栏「就选它」在 y≈1292，可见区只到 646。请核对中英三档实点与焦点。选中时露出带牌名的预览和两个操作，取消回到原牌；不能依赖玩家猜到还有下一屏。自动撤销只保留状态行原因。
- 与 1V `2a4d9c97e` 共改选牌基类和窗口。Git 模拟组合没有文本冲突，仍需核对切换选牌、求饶、探头时焦点与滚动不串，净省金为零不扣次。保留两份专属测试。向 L1-04、L2-03 提供复测版本与未核范围，勿改主开发分支。

## 2026-12-16 · L1-04 实局接入增量

[#1534](https://github.com/oZlUche/packsoudc/pull/1534) `d4cfdcd8c2863d07e6b6aebfd92827c49f636ab8` · [主线定向报告](../../../reports/testing/2026-12-16-faithless-and-sun.md) · [设计决定](../../推进/acceptance.md#sun-and-faithless)。只增加候选实局范围，保留原 1T 复测。修复线程和排查线在独立分支处理，不改主开发候选。

- **默认关闭**。[选择](https://github.com/oZlUche/packsoudc/blob/d4cfdcd8c2863d07e6b6aebfd92827c49f636ab8/core/run/game_flow.gd#L1124)与[出发](https://github.com/oZlUche/packsoudc/blob/d4cfdcd8c2863d07e6b6aebfd92827c49f636ab8/core/run/game_flow.gd#L1736)直接调用[写入](https://github.com/oZlUche/packsoudc/blob/d4cfdcd8c2863d07e6b6aebfd92827c49f636ab8/core/run/p07/p07_faithless_run.gd#L80-L96)。[场景测试](https://github.com/oZlUche/packsoudc/blob/d4cfdcd8c2863d07e6b6aebfd92827c49f636ab8/tests/ui/test_p07_faithless_run_flow.gd#L21-L34)只预置万神院资格，不要求开试验，仍进入专属选牌。请对照同槽同种子开关两路，关闭时不新增旗标、本趟记录或专属选择，不动原求饶。开启时按明确选择生效。核对既有试验档和普通档隔离。
- **旧确认待核**。[界面成交](https://github.com/oZlUche/packsoudc/blob/d4cfdcd8c2863d07e6b6aebfd92827c49f636ab8/ui/game/ransom_screen.gd#L154-L157)在按下时重新报价再传快照。[校验](https://github.com/oZlUche/packsoudc/blob/d4cfdcd8c2863d07e6b6aebfd92827c49f636ab8/core/run/p07/p07_faithless_run.gd#L343-L361)比较传入值，未见远征身份。已有直接传入旧值的用例不能证明界面持有上次显示值。请在显示后改变事件、原价、同价物顺序、余次，含应付不变和另一趟同号事件。旧确认须拒绝并刷新，重新确认前不交物、不扣钱或次数。属静态风险，未实测误扣。
- **界面与退出**。中文大字 6 级两张专属牌图标为空圈，按上方设计决定处理并核对双语三档。定向退出有 5137 个资源未释放，大字走查退出有 ObjectDB、纹理、RenderingServer 日志。请与相同基线同入口对照，区分工具清理与游戏运行期问题，不据此认定实局泄漏。合并报价读档另见 [QA-Ransom-Save-More](QA-Ransom-Save-More.md)。
