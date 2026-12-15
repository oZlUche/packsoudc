# 2026-12-15 · P07-0 大地试摆与 P06-3A 遗失筛选

**核心玩法支持继续开发。** [大地试摆](https://github.com/oZlUche/packsoudc/pull/1397)的正式测试命令仍失败。[筛选模块](https://github.com/oZlUche/packsoudc/pull/1393)正常选择可接入，异常定义 ID 单列。两份候选独立验证，均未合并。结论范围见[验收页](../../collaboration/推进/acceptance.md)。

## 版本与主线实测

从 Git 分别导出下表两个提交，独立 HOME、TMPDIR 和项目缓存，显式设置 GODOT 为 4.7.1.stable.official.a13da4feb。未使用环境默认的 4.6.3。两次定向均无跳过、套件统计缺口或 SCRIPT ERROR。统计中的空缺口不能证明所有设计场景已验。

| 候选与基线 | 执行与证据 | 判定 |
|---|---|---|
| [fed319a98](https://github.com/oZlUche/packsoudc/commit/fed319a981f1e5d95e61bb217a4bc38784d40b86) 对 7c0ed0049 | `bash tools/test.sh --related test_p07_earth_trial test_fonts_168`，[统计](evidence/2026-12-15-earth-selector/earth.json)、[错误](evidence/2026-12-15-earth-selector/earth-errors.txt) | 核心 58、界面 128、字集 42 项断言成立。独占窗口错误 5 次，命令退出 1 |
| [c4d7c74c5](https://github.com/oZlUche/packsoudc/commit/c4d7c74c501207e5b90d6561fe915e826d095ad4) 对 4ad09312e | `bash tools/test.sh --focus test_p06_loss_selector`，[统计](evidence/2026-12-15-earth-selector/selector.json) | 选择 65、拒绝 85、只读 6 项断言成立，非预期 ERROR 0，退出 0 |

## P07-0

[执行单](../../collaboration/推进/P07-0-earth.md)与[开发简报](https://github.com/oZlUche/packsoudc/blob/fed319a98/docs/collaboration/推进/2026-12-15-claude-P07-0-earth.md)。简报内候选写 19b94710e。对照提交确认 2019a6090 另改注释和显示字符，fed319a98 只增变更记录。本次测完整 PR 头。试摆复用正式区域判定和支柱层数计算，开关默认关闭。

| 目标 | 独立验证范围与保留项 |
|---|---|
| E1 摆法 | 2×2 钢圆盾从 (0,1) 大地的 32 护甲，到 (1,1) 支柱的一次五层增益，再到 (2,2) 穹顶的 20 真实伤害。三种布局与实际编译对照。另核对替代位置、缺格、跨区、窄棋盘、未参战和关闭示例牌 |
| E2 操作 | 万神院入口开关、悬停不落子、放下、越界拒绝、连续撤销、重置、禁止提交与返回的断言成立。独立窗口重放成功。未据此认定同帧连续开窗已无错，未亲测鼠标右键取消 |
| E3 隔离 | 草稿重开、存档序列化和编号计数检查成立。[既有检验](2026-12-15-qa-joined.md)另在 19b94710e 核对 288 组与同名实物。未证实三组相同种子出征的下一次抽牌和重选完全一致，交 [QA-Earth-Isolation](../../collaboration/qa/未解决区/QA-Earth-Isolation.md) |
| E4 界面 | 中英文三档控件边界断言运行，受窗口错误限制。独立渲染中文中号和英文大号各 8 帧，两个进程退出 0。抽看中文悬停显示护甲 32 降至 0、增益 0 升至 1、格挡 7 不变，英文穹顶显示 20 真实伤害，右栏可滚动 |
| E5 候选 | 重新生成[牌池表](https://github.com/oZlUche/packsoudc/blob/fed319a98/docs/reports/testing/evidence/2026-12-15-p07-0-earth/earth_pool.md)，与提交文件逐字节一致。41 张中默认可抽 26 张，五种状态各抽普通与质变位各 200 次，未抽到隐藏牌。质变耗尽回退通用牌。未逐级实走全部关键等级 |

复跑牌池用 `"$GODOT" --headless --path . --script res://tools/p07/earth_pool.gd -- "$TMPDIR/pool.md"`，退出 0，SHA-256 为 `2ecfb2b4d07bfea7a7308bf63a577cc7d3bc91ea42eeb591571b069e9f2728d7`。图形用 `PACKSDC_TEXT_SIZE=medium xvfb-run -a "$GODOT" --path . --rendering-driver opengl3 --audio-driver Dummy --script res://tools/p07/earth_trial.gd -- --shot="$TMPDIR/shots" --lang=zh`，第二组换为 large、en。共享截图目录不可用，未提交新截图。[开发侧参考图](https://github.com/oZlUche/packsoudc/tree/fed319a98/docs/reports/testing/evidence/2026-12-15-p07-0-earth)与本轮生成帧分开看待。

**工具与历史日志。** 候选上连续开子窗口的 5 条错误不属于预期负例。检验线在[独立修复分支 60146c07e](https://github.com/oZlUche/packsoudc/pull/1395#issuecomment-7732342917)记录两种后端各 186 项、退出 0。未把该结果计入当前候选。图形进程退出另有纹理、RID 与资源未释放提示，两次均报 3455 份资源。与[历史清理日志](2026-12-13-p02.md)同类，未定位根因或认定为玩家操作故障。

## P06-3A

[任务卡](../../collaboration/推进/发布/P06-3A.md)限定只读筛选。实测同值 a、b 按稳定键取 a，逆序和轮换不变，提升 b 的基础价值后改选 b。已保护、消耗品、名单外条目不能挤掉合格装备。旧行囊优先，重复键拒绝，空名单无候选，原始输入不变。

[QA-Selector-Blank 原始证据](https://github.com/oZlUche/packsoudc/pull/1393#issuecomment-7732454039)来自排查 Codex。主线审查差异确认实物键与定义 ID 的空白检查不同，未重复跑其排列和异常探针。[同编号裁决](../../collaboration/qa/未解决区/QA-Selector-Blank.md)仅限制异常输入。未验证真实战败、存读、原件交接或追索。二线可在交出自测和简报后接落点选择。

本轮仅做中间节点核心验收。未跑整套回归和全项目静态警告，未合入修复。真人体验与实际设备待统一验证。
