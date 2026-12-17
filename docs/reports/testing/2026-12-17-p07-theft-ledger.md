# P07 · 战后伤药、行动余量与原地再挑战

2026-12-17 · 主 Codex 独立定向 · [退出码、对照表、回放逐步记录与截图校验值](evidence/2026-12-17-p07-theft-ledger/results.txt) · [推进区答复](../../collaboration/推进/acceptance.md#theft-ledger)

三份候选分开检出，6 个选中套件共 1247 项断言通过，选中范围跳过 0。下述命令退出码均为 0。只确认演练路径，未放行开发合流或整阶段。

| 任务与被测版本 | 核心与界面 | 另测 |
|---|---|---|
| [T19 #1759](https://github.com/oZlUche/packsoudc/pull/1759) `6a5c9a3926245782be8f9bf4d0f61a87ce86d168` | 52 + 382 | E1 分支表，中文大号窄窗 14 步无偏差 |
| [T21 #1760](https://github.com/oZlUche/packsoudc/pull/1760) `373d10c7ecf7167592f30507c99fced80b17e4b1` | 60 + 27 + 687 | 两种取物顺序，中文大号 1280×1000 图形回放 28 步无偏差 |
| [T28 #1763](https://github.com/oZlUche/packsoudc/pull/1763) `72b7322c6f98d9f2e7e7b1d93fb873f7dc11c9ad` | 核心 39 | 窗口与图形未测 |

## 实测路线

- **T19**　核对认领后新增的演练、窗口、工具与测试。E1 种子 20261222，初始 3 次。枚举两手的四个合法分支，先拿短剑 11，再拿同名的 12，余 1，结算保留伤药 13 和小背包 14。三种拿走伤药的选择都不达标。对照只拿一件、丢弃、重试、两级提示和 E3 空池不扣，手柄返回为模拟输入。
- **T21**　相较 0bf15ca60 新增窗口、重开回放并改为仅接受的请求能更新重发对象，故重跑核心。其他牌不休息时第二手后余 0，付不起溜走。其他牌并休息或留一手不休息，付后都余 0。留一手并休息从 4/4 到 2/4，付费后 1/4。取消休息、未整理时再取、重发、换顺序与读回均按回执。第二手失手照扣并保留首件，空池不扣且随后禁用，再挑战免费离场仍保留原判定。拒绝与未达标均为预期反例。
- **T28**　核实际新增的核心和测试。初次取物并付费溜走，读回留在 E，余 1 次，倒计时 3。直走 B 缺再接敌，绕 A 回 E 后走 B 用 3 步，原地再挑战、免费脱身后走 B 为 1 步，余时 2，仍持首件且原敌产生新遭遇。另含换敌、丢物和中途读回。

## 复现

Godot 4.7.1.stable.official.a13da4feb，独立 HOME，复用导入缓存。每份先运行 `godot --headless --import`。T19 的 NAME 取 theft、SIZE 取 --narrow，T21 分别取 ledger 与 --size=1280x1000。OUT 为各自输出目录。图形为 Xvfb、Mesa llvmpipe。

```bash
xvfb-run -a -s '-screen 0 1920x1200x24' godot --rendering-driver opengl3 --audio-driver Dummy -s res://tests/run_tests.gd -- "/test_p07_trial_$NAME"
godot --headless -s "res://tools/p07/p07_trial_$NAME.gd" -- --table
PACKSDC_TEXT_SIZE=large xvfb-run -a -s '-screen 0 1920x1200x24' godot --rendering-driver opengl3 --audio-driver Dummy -s "res://tools/p07/p07_trial_$NAME.gd" -- --replay --lang=zh "$SIZE" --shot="$OUT"
# T28
godot --headless -s res://tests/run_tests.gd -- /run/test_p07_trial_revisit
```

## 异常、引用和边界

- 开发者报告 T21 无头回放有 4 条变换报错，交 [QA-Trial-Viewport](../../collaboration/qa/未解决区/QA-Trial-Viewport.md#t21-input)。本次独立图形回放未见此错误，未复测无头窗口。虚拟显示器另有 V-Sync 提示。导入先记退出码，截取输出上限 130000 字节，T19、T28 截取时日志管道关闭，未核导入尾部。附件只列导入退出码，图形帧只留哈希。
- [T26 #1758](https://github.com/oZlUche/packsoudc/pull/1758) 自 347904fb7 至 0c65ed3bd 只补交件材料，沿用[前次定向](2026-12-17-p07-six-trials.md)。[检验线 #1762](https://github.com/oZlUche/packsoudc/pull/1762) 另核 T03 重复开窗对象累积、T16 工具与 T23 抽样。引用结果均未计入本次断言。
- 未覆盖实局掉落与存档、完整语言字号矩阵、真人操作、实机及全量回归。
