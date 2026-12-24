# P07-L2-07 · 占星师改星演练窗

2026-12-16 · [任务](../../collaboration/推进/发布/P07-L2-07.md) · [#1576](https://github.com/oZlUche/packsoudc/pull/1576) · [8518ac371](https://github.com/oZlUche/packsoudc/commit/8518ac37113e2e161dcdbde31ec199c59cf3e30b) · [推进区结论](../../collaboration/推进/acceptance.md#star-window-pick)

**演练窗核心交互通过开发交接。** 六组图形重放都在第 6 步报一次格式化错误，重放汇总没有计入这项错误。仅战斗样图的提示本身可见。工具问题转 [QA-Star-Reroll](../../collaboration/qa/未解决区/QA-Star-Reroll.md)，不影响后续独立开发。

## 范围与复现

对比[已验规则版](https://github.com/oZlUche/packsoudc/compare/ecff6e359f40427497bb69f7953c1273cd1509bb...8518ac37113e2e161dcdbde31ec199c59cf3e30b)，新增演练窗、样图显示、工具及 UI 测试。演练副本多清理 hp_mult、stamina_mult，恢复过程的两个局部变量改名。git diff --check 通过。未加载其他开发或修复分支。根分区已满，独立内存盘导出指定版本的项目、脚本、资源、数据、工具、测试和所需文档，隔离 HOME。Godot `4.7.1.stable.official.a13da4feb`。

```bash
"$GODOT" --headless --path . --import
"$GODOT" --headless --path . --script res://tests/run_tests.gd -- /test_p07_star_reroll
"$GODOT" --headless --path . --script res://tools/p07/p07_star_reroll.gd -- --table
# Xvfb 1920×1200，Mesa llvmpipe。每组使用独立 HOME 和输出目录。
PACKSDC_TEXT_SIZE="$tier" "$GODOT" --path . --audio-driver Dummy --rendering-driver opengl3 \
  --script res://tools/p07/p07_star_reroll.gd -- --replay "--lang=$lang" "--shot=$out"
```

导入、定向、对照表均退出 0。定向通过 962 项，含目标与概率 152、八牌 135、[界面](https://github.com/oZlUche/packsoudc/blob/8518ac37113e2e161dcdbde31ec199c59cf3e30b/tests/ui/test_p07_star_reroll.gd) 675。三套件跳过 0，工具报告未覆盖 0。包含原规则的重测，未与[上次记录](2026-12-16-rush-star-core.md)累加。

| 语言 | 字号 | 每组步骤 | 每组不符 | 每组截图 | 每组退出码 | 每组格式错误 |
|---|---|---:|---:|---:|---:|---:|
| zh | small、medium、large | 24 | 0 | 23 | 0 | 1 |
| en | small、medium、large | 24 | 0 | 23 | 0 | 1 |

### 操作与结果

- 查看 1 号战斗点，事件与搜索各 2/7。仅战斗样图没有可改目标，余两次。构造缺敌人池时 10 号保留宝箱，仍余两次，符合预期负例。
- 第一趟 04S2、04S1、04S3、04P1、04P2。远引可选恰好相隔三条边的 9 号。6 号双解揭出搜索和商店，扣一次，选之前未替换，不能保留原类型。选商店后生成路标。5 号揭晓搜索后悔棋，保留事件，余零次，本章锁点。走向 3 号用掉路标，耗时 0。抵达 6 后，7 号战斗记录首次自主命中加 4。
- 第二趟 04S4、04P3、04P4 和两个通用位。避忌排除事件，搜索变为 2/5，仍能看原表。改为搜索点后抵达得 4 经验，余一次的首战记盾 8，下一章首战记盾 16。两趟涵盖指定八个 ID，缺项为空。对照表列出无牌、持牌未使用与使用结果。
- 重启回到全池无牌，返回关闭。重放检查物品编号、全局随机流和用户目录非日志缓存文件。自动重放以控件信号驱动。独立抽看两语大号双解与避忌、中文大号仅战斗、失败、悔棋、战斗及小中号关键帧，未逐帧确认全部截图。

### 日志及限制

[重放第 6 步](https://github.com/oZlUche/packsoudc/blob/8518ac37113e2e161dcdbde31ec199c59cf3e30b/tools/p07/p07_star_reroll.gd#L224-L230) 的代表日志如下。中英文各三档均出现，另有软件渲染不支持切换垂直同步的警告。

```text
STEP 6/24 battle_only
ERROR: String formatting error: not all arguments converted during string formatting.
[0] _do (res://tools/p07/p07_star_reroll.gd:227)
REPLAY OK · 24 steps · 0 mismatches
```

没有观察到阻断演练的玩法错误。样图和账目不证明正式出征、真实伤害或账号奖励入账。未独立验证全部组合、旧档迁移、物理输入、真人体验或实机，未做阶段完整回归。共用改点修复另走检验线。
