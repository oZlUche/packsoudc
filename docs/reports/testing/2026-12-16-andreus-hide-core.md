# P07-L1-07 · 安德烈乌斯的藏身

2026-12-16 · 主 Codex · [#1566](https://github.com/oZlUche/packsoudc/pull/1566) · [交接决定](../../collaboration/推进/acceptance.md#hide-graft)

**A1 核心通过开发交接。** 同敌对照中，留出同包 2×2 挡住了 11 点，往唯一空区填一格就失去保护。只在候选上实测，未放行付费探头或整个 P07。

## 独立实测

Godot `4.7.1.stable.official.a13da4feb`，Linux，隔离用户目录。根分区已满，在内存盘导出对应版本的资源、数据、脚本、项目、测试和内容检查依赖。两段差异均经 git diff --check，导入退出 0。下表各行按对应提交单列，调试重放不另加计数。

| 提交与命令 | 结果 |
|---|---|
| [核心差异](https://github.com/oZlUche/packsoudc/compare/0cfe4f0bac0235205b9c5aa390fcd6692505980e...2b54fb293c9259f2073ca48b65c64a13036b5114) `2b54fb293`，`bash tools/test.sh --focus test_p07_andreus_scout_run` | 1 套件 37 项，退出 0 |
| 同上，`"$GODOT" --headless --path . --debug --breakpoints res://tests/run/test_p07_faithless_run.gd:202 --script res://tests/run_tests.gd -- /test_p07_faithless_run`，断点继续 | 规则 83 项、界面 37 项，退出 0 |
| [战前及流程增量](https://github.com/oZlUche/packsoudc/compare/2b54fb293c9259f2073ca48b65c64a13036b5114...cc9a8c2667fc2c1566768c76e222671c208b1bc6) `cc9a8c266`，`bash tools/test.sh --focus test_p07_andreus_scout_run_flow` | 1 套件 56 项，退出 0 |
| 同上，Xvfb、Mesa llvmpipe 下分别以 zh、en 执行 `PACKSDC_TEXT_SIZE=large "$GODOT" --path . --rendering-driver opengl3 --script res://tools/p07/p07_andreus_scout_run_shot.gd -- "$OUT" "$LANGUAGE"` | 各 4 帧，各退出 0。核对选牌、无整块、就绪、战记。两种语言首击均显示抵消 11、扣血 0 |

### 从选牌到战斗

[流程入口](https://github.com/oZlUche/packsoudc/blob/cc9a8c2667fc2c1566768c76e222671c208b1bc6/tests/ui/test_p07_andreus_scout_run_flow.gd#L125-L182)。开候选，预置到访，种子 38，无信出发，出生点 7。测试辅助升到 6 级，选牌窗点藏身。三组都将生命上限设为 10,000，直接调同一战斗点 26 的 fight_content。只比较机制，不能外推普通血量胜负。另一路经走图到战前屏，挪出空位、填格、拿走，提示随摆法变化，调用开战后确实挡下 11。改选谈判时无藏身提示和规则。

在流程脚本第 180 行断点读 locals，继续运行退出 0。三组首击均在 1.2 秒，原伤 11，格挡和护甲吸收均为 0。

| 摆法 | 首击实扣 | 累计掉血 | 时长 |
|---|---:|---:|---:|
| 原样 | 11 | 345.5 | 12.7236 秒 |
| 调整后右包 (4,1) 起留空 | 0 | 345.5 | 13.9 秒 |
| 同一摆法填入不参战的 ale | 11 | 356.5 | 13.9 秒 |

只有后两行装备及战斗时长一致，差 11。原样组仅核无整块。前一提交的无信选位检查覆盖通用回退、两张谈判牌及 24 级选择藏身。

### 构造输入与边界

[核心测试](https://github.com/oZlUche/packsoudc/blob/2b54fb293c9259f2073ca48b65c64a13036b5114/tests/run/test_p07_andreus_scout_run.gd)用构造的背包和伤害包。断点 63、86、105 读 locals。两只 3×3 包各有 4 块，跨包 2 块不计。两包中心各占一格，只剩跨包，清掉一侧中心恢复 4 块。多块不叠加。防御后余伤 18、19 分别扣 0、1。连续 5、5 扣 0、5。同刻三段 7 扣 0、7、7，剩 86。两次 20 只抵消一次 18，剩 78。先全挡、持续伤害、效果伤害和自伤不花掉机会。

## 交检验与未测

- [QA-Faithless-Scout](../../collaboration/qa/未解决区/QA-Faithless-Scout.md) 已收全挡时首次掉血字段及战前可读性证据。未认定玩家已看到错误估时。
- 各套件跳过和工具报告的未覆盖均为 0。两次 focus 无脚本错误或非预期错误，未见需解释的预期负例报错。图形首次因默认路径找不到 xvfb-run 退出 127，使用本机已有 Xvfb 重跑。音频回退、垂直同步及退出资源日志见 [QA-Earth-Preview](../../collaboration/qa/未解决区/QA-Earth-Preview.md)。共享截图目录未挂载，表中保留读数，按命令可重放。
- 未独立覆盖锁格、改信暂停、普通血量对战、付费探头、其余字号、完整回归。真人与实机另排。后续按 [A2](../../collaboration/推进/发布/P07-L1-07.md) 接续。
