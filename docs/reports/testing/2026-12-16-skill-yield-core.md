# P07-L2-06 · 技巧让手的单次调度与演练窗

2026-12-16 · 主 Codex · [候选 #1569](https://github.com/oZlUche/packsoudc/pull/1569) · [交接范围](../../collaboration/推进/acceptance.md#skill-yield-core)

**单次调度和演练核心通过开发交接。** 首批核 [`a0f6173e6`](https://github.com/oZlUche/packsoudc/commit/a0f6173e651271a70c6b9bf853975f4426376f87)。从[认领到首交](https://github.com/oZlUche/packsoudc/compare/06aa2847dd5b4b15d89547de33ad736f14f8a0e3...a0f6173e651271a70c6b9bf853975f4426376f87)仅新增专用规则、演练样本和测试及更新本人记录，git diff --check 通过。让手使用让出方的冷却副本，[重新排队时计入正常冷却](https://github.com/oZlUche/packsoudc/blob/a0f6173e651271a70c6b9bf853975f4426376f87/core/run/faith/p07_skill_yield_cadence.gd)，[账目](https://github.com/oZlUche/packsoudc/blob/a0f6173e651271a70c6b9bf853975f4426376f87/core/run/faith/p07_skill_yield_effect.gd)核接手方实际出手与支付。共享调度器未改。

## 独立复现

根分区已满，将对应提交的项目配置、资产、数据、脚本、工具、测试和内容检查依赖导入独立内存盘目录，隔离 HOME、TMPDIR。Godot `4.7.1.stable.official.a13da4feb`。

1. 在项目目录运行 `bash tools/test.sh --focus test_p07_skill_yield`。1 套件 98 项通过，跳过 0，工具报告未覆盖 0，脚本错误和非预期错误均为 0，退出 0。
2. 用以下命令在[原测试](https://github.com/oZlUche/packsoudc/blob/a0f6173e651271a70c6b9bf853975f4426376f87/tests/run/test_p07_skill_yield.gd#L124-L213)读三处局部变量。每次输入 `locals` 后用 `c` 继续。退出 0，重放不重复计数。

```bash
file=res://tests/run/test_p07_skill_yield.gd
"$GODOT" --headless --path . --debug --breakpoints "$file:145,$file:179,$file:213" --script res://tests/run_tests.gd -- /test_p07_skill_yield.gd
```

[受控演练](https://github.com/oZlUche/packsoudc/blob/a0f6173e651271a70c6b9bf853975f4426376f87/core/run/faith/p07_skill_yield_practice.gd) 用真实战斗调度，种子 20261216。两件物品副本的冷却设为 1 秒，耐力消耗 2 和 5，关暴击，对手不行动。以下为实读记录，定点数换算为游戏单位。

| 初始耐力 5 | 第 1 秒发生的事 | 余量 | 连击 |
|---|---|---:|---|
| 原顺序 | 匕首付 2，短剑缺耐跳过 | 3 | 0 → 1 → 0 |
| 匕首让给短剑 | 仅短剑付 5 并出手，匕首第 2 秒再就绪 | 0 | 0 → 1 |
| 换序并让短剑让给匕首 | 仅匕首付 2 并出手 | 3 | 0 → 1 |

每秒回 5 的另一组在第 1 秒让过，第 2 秒耐力回满，匕首正常付 2，短剑缺耐，连击从 1 到 2 再清零。没有第二次让手。

<a id="window"></a>
## 演练窗增量

交接期间二线补交 [`a5af1619e`](https://github.com/oZlUche/packsoudc/compare/a0f6173e651271a70c6b9bf853975f4426376f87...a5af1619ebb3f5571a64abf745a109597ed38e97)。增量为演练账目、界面、工具及测试，未改共享调度器。差异空白检查通过。更新导出目录后再次无头导入退出 0。

- `"$GODOT" --headless --path . --script res://tests/run_tests.gd -- /test_p07_skill_yield` 退出 0。核心 98、界面 617，合计 **715**，前版 98 不再累加。跳过和工具报告的未覆盖均为 0。含中英三档四种界面状态的尺寸检查。
- `"$GODOT" --headless --path . --script res://tools/p07/p07_skill_yield.gd -- --table` 退出 0。核对下表几组结果。表内用原样 → 让手，均为相同种子下的演练副本。
- Xvfb、Mesa 软件渲染，分别将 LANGUAGE 设为 zh 和 en，OUT 为临时输出目录。执行 `PACKSDC_TEXT_SIZE=large "$GODOT" --path . --audio-driver Dummy --rendering-driver opengl3 --script res://tools/p07/p07_skill_yield.gd -- --replay --lang="$LANGUAGE" --shot="$OUT"`。两次各 22 步、0 不符、退出 0，各生成 21 帧。抽看第 02、14、18、19 帧。选中项可读性见 [QA-Skill-Yield](../../collaboration/qa/未解决区/QA-Skill-Yield.md)。未向仓库添加临时截图。

| 样本 | 伤害 | 结尾连击 | 对照 |
|---|---|---|---|
| a1_five 默认 | 4 → 8 | 0 → 1 | 原样缺耐一次，让手后无缺耐 |
| a2_steady | 4 → 8 | 2 → 4 | 原样断连留两层，让手后没有断连 |
| a2_zanshin | 8 → 8 | 1 → 4 | 原样断连多打一次，让手保住层数但少一次额外出手 |
| a2_second | 12 → 12 | 0 → 0 | 第 2 秒按原规则出手，本场不再让 |

## 边界及限制

- 实跑套件还核对耐力 7、1、3，第三件竞争、相差 0.0001 秒、同一件、替换同名件、零费用、无技巧、反序及额外消耗。调用、追加和连带等只核冷却询问。预览前后对照原顺序、事件、物品定义、编号、随机流与用户文件列表。
- 负例通过正常规则返回原因，未见预期报错。首交套件退出有 255 个 ObjectDB 实例，增量套件 1,343 个，数字表 267 个，图形每语种 519 个。以上各有 5 个资源残留，图形另有垂直同步警告。已随检验单交接，未证实运行中持续增长。
- 未核正式出征、发现入册、全部装备组合、小中号实际像素和真人操作。完整回归归检验线，真人与实机另排。
