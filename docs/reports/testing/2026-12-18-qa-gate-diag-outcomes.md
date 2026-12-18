# 12 月 18 日 · 门禁、诊断与战败结算

[原单回填](../../collaboration/qa/未解决区/QA-Entrust-Coverage.md#qa-gate-diag-outcomes)。宿主 #1838 30ddb13dc7efb2d5a3a6f3ab9b66959e86963fbc，已含 #2282、#2284。两修复分别将相对 69aabfad4 的脚本与专项测试差异叠在宿主隔离副本，未互叠。对照 [#2280](2026-12-18-qa-gates-intel.md)，以下为独立定向结果。

## 两项修复通过

- MOD-313 [#2293](https://github.com/oZlUche/packsoudc/pull/2293) 6f58f0c2548f1dfe8e73d696b2fb3ebae2cf90b2。[门禁日志](evidence/2026-12-18-qa-gate-diag-outcomes/gate.txt)。free_mode 临时门点 2，空手被拒、一次或连续暂离、走回与原地重开、暂离或完成后字典读回，出示伤药后余额止于 7，交费 65 → 35，再走回不重结。完成后 visited 真、revisit_event 假。钟房仍可暂离再选。教学精英定位夹具完成后旧标记清掉，未完整通关教学。
- MOD-290 [#2294](https://github.com/oZlUche/packsoudc/pull/2294) 0ae230d43a12532b5da611241711d49a475429a2。[诊断日志](evidence/2026-12-18-qa-gate-diag-outcomes/diag.txt)。同进程捕获写盘读回，种子 41、状态 -5913807926970218086、时限 30 秒。无调用、手设、测试定义正常编译三组 UID、调用、停手和最终资源一致。分别 163、181、188 条事件无首差，胜方和秒数为 0 / 9、1 / 13.8、1 / 14.4。原手设反转消失。旧无调用包读取为 0 / false。旧证据缺 build，正式重现命令拒绝，未强制放行。额外验证解码后在本构建重建输入与原摘要一致，仅说明兼容性。

## 宿主移交核查

**MOD-336、338**　[终局与逃跑](evidence/2026-12-18-qa-gate-diag-outcomes/end.txt)。free_mode 种子 1，测试配置接 GameFlow.choose_event，监听 defeated 和 phase_changed，用调用原实现的 MetaState 子类计 absorb。临时事件耗时 30、侵蚀扣 99，先报 erosion 再报 vitality_depleted。猎手放脚下，关闭求饶，逃跑率 0.000001，体力 1 失败扣 3，先报 hunter 再报 vitality_depleted。均只转战败一次、保留首因、吸收一次、凭据一条，再次刷新仍各一。没有重复结算证据。建议一线在首次战败后抑制重复通知。

同猎手首次显示 50%，加成改为 0.3，重挂遭遇仍显示 50%。指定随机状态使抽值 0.7280859，逃跑成功且冷却 1，符合 80%。另一次默认加成起点为 70%，单独留证。建议复用事件时刷新标签。人工改数、定位与选取随机状态，未证实正式内容能自然改变同一猎手的加成。

**MOD-347**　[观看日志](evidence/2026-12-18-qa-gate-diag-outcomes/view.txt)。合成十秒战报，实例化正式战斗屏，调用跳过和时间轴鼠标按下、拖动、松开。第 2 秒跳至 10.001 或拖至 8，4～6 秒的 60/80 伤害未播放，_shown 均记未跳过且展示 2 秒。两击同在第 4 秒时窗口 4～4，份额 75%，展示 0 秒。旧记录仅有落点，按裁定缺起点标未知，后续记录起落两点。影响观看统计。

**离线统计**　[对照日志](evidence/2026-12-18-qa-gate-diag-outcomes/offline.txt)。未写玩家状态。

| 原编号 | 输入与结果 |
|---|---|
| MOD-343 | 奖池种子 5，零抽样命中率 NaN，10 次对照首项 0.5 |
| MOD-345 | burst 一份配装请求三场，清空敌池后有效零场、胜率字段 0.0。正常池三场胜一。无场不能按全败计 |
| MOD-346 | 保留四档清空敌人，均零场，实选档 1，HunterBench.run 仍推荐 0。正常池请求零场会至少打一场。decorate 全缺时返回空，按档 2、1 顺序输入 0.3/0.7 取 1，0.4/0.6 和 0.5/0.5 取 2。建议单列等距并列和原值，缺测不参与推荐 |

## 执行与未覆盖

Godot 4.7.1.stable.official.a13da4feb，独立 HOME 和 XDG。证据分隔行下是脚本与原始输出。脚本置于副本根目录。命令前缀 `timeout 125 /tmp/Godot_v4.7.1-stable_linux.x86_64 --headless --path <副本> -s res://` 后接下列脚本。套件使用 tests/run_tests.gd -- 后接筛选词。

- #2293 gateqa.gd、onceqa.gd，test_qa_gate_313（45），test_extract_revisit_1022 test_entrust_event_338 test_rest_event_193 test_event_layer test_node_events（695）。
- #2294 diagqa.gd、legacyqa.gd -- <旧包>，test_qa_mod290_calls test_diag_pack（81）。旧包取 [原无调用包](evidence/2026-12-18-qa-gates-intel/base.diag.tres.txt) 去 .txt。tools/reproduce_battle.gd -- <旧包> 退出 4，为预期负例。
- 宿主 endqa.gd、bonusqa.gd、watchqa.gd、offqa.gd、emptyqa.gd、emptytier.gd。
- 除上述退出 4 外均退出 0。共 821 断言，失败、跳过及筛选内未覆盖均 0。部分进程退出有对象、资源、RID 未释放提示，日志保留。未做组合全量或双语多字号图形回归。真人与实机未测，未作阶段放行。
