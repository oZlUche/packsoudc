# 12 月 17 日 · 食堂复测、试摆格挡与同名晶石

main 从 `d3c908f4c` 至 `60e1729ad`。按[食堂裁决与 A2 移交](../../collaboration/qa/未解决区/QA-Entrust-Coverage.md#mod10-a2)及[借包差异](../../collaboration/qa/未解决区/QA-Entrust-Coverage.md#practice-loan)续验。[日志摘录](evidence/2026-12-17-qa-canteen-trial/results.txt)及同目录脚本为本轮证据。

Linux Godot 4.7.1.stable.official.a13da4feb，medium。复用上轮各隔离副本及导入缓存，按 Git 差异替换运行文件，每进程独立 HOME。探针去掉 .txt 后放 tests/run，窗口及面板放 tests/ui。一般命令为 `--headless -s res://tests/run_tests.gd -- 筛选词`，图形改用 Xvfb 1920×1200、Compatibility、Dummy 音频，驱动不支持调 V-Sync。所有套件自报跳过及未覆盖为 0，实际边界另列。

## #1846 旧面板

[fix-04 候选](https://github.com/oZlUche/packsoudc/pull/1846) `76f605209`，代码 `92acfc34f`，目标 [#1825](https://github.com/oZlUche/packsoudc/pull/1825) `486daccb7`。沿用[上轮原探针 test_qapot](evidence/2026-12-17-qa-canteen-route/test_qapot.gd.txt)，未改原断言。

- 图形筛选 test_qapot test_qa_mod07_canteen_gate，60 项通过，退出 0。关停前后拿起、锅到仓、旧面板烤肉、菜单与重新开启对照通过。
- test_qa48_pot 反向四组，关闭后拿起、抓取后关闭、尝试转存外部暂存容器、主动取消。验证原 UID 实例与坐标、余额、磁盘，直接尝试单卖与批卖食材均拒绝。重开备餐并关闭出发用餐及局内烤制，食材仓到锅成功，读盘锅 2、仓 0。原探针两个视图未完成排版，重开落点未命中，reverse 8/50 失败退出 1。明确分离两视图位置并选锅内空格后 reverse2 全 50 项通过，退出 0。外部暂存是构造的拖放目标，未覆盖所有营地页面切换。
- [#1838](https://github.com/oZlUche/packsoudc/pull/1838) `a2cd95658` 未带该修复。相同 test_qapot 图形退出 1，4/28 失败。关备餐后仍能将豆移入仓和将熊掌转为主仓烤肉，分别写盘。两版结论分开，须向继承线同步。未验完整开局确认取消，生食原测试仍待补。

## MOD-10 试摆格挡偏高

`a2cd95658`，自由模式种子 5，孤王行囊内单放带词条反击小盾 UID 901。用真实 RunState 开局，按两个开关各开关一次组成四组。核对 compile_player(true)、compile_player(false)、原件审计、LayoutTrial.original 和实际 LayoutTrialWindow 展开详情。战斗编译与普通预览一致，原件未变。表内为格挡点数，日志数值按 StatMath.ONE 换算。

| 独行 | 词条效果 | 编译与普通预览 | 试摆详情 |
|---|---|---:|---:|
| 开 | 开 | 11 | 11 |
| 开 | 关 | 8 | 11 |
| 关 | 开 | 7 | 11 |
| 关 | 关 | 4 | 11 |

test_qa48trial 无头、test_qa48window 图形各 3/16 失败，退出均 1。界面文字确为「格挡 11 = 11」。另有图形退出残留 1 资源及 RID。core/run/layout_trial.gd:133–141 的 measure 新建上下文未带 mod08，建议复用本局只读开关快照，复测初始与移动后对比、撤销和取消。未证明实战多给格挡。

## 搜索与消耗

- test_qa48build 18 项，test_qa48bag 2 项，退出均 0。沿 P04 真实普通搜索会话，构筑开启、临时隔离遇敌，非整趟走图。种子 1 双刃、28 黄铜板和皮甲在停新词条时物品序列不变且不打词条。28 出铆钉挎包，121 依日志顺序搜至节点 31 出孤王行囊，同种子关额外包后均不出。关额外包会改变抽取池，未要求其他物品逐件相同。构造棋盘四组独行与词条效果均与逐组去效果对照一致。build 退出残留 3703 资源，未归因实局。
- test_qa48wear，种子 4，7 → 16 → 26，速施法杖与两枚同名 fire_crystal_low。初版第二枚落点 x=5 不合法，1/3 失败退出 1。改 x=3，34 项通过退出 0。两局仅 UID 4 供能。磨损开 27/27 → 26/27，关仍 27/27。真实胜场各一次，重复开战拒绝，原实例未换，两次读回数值与开关一致。未覆盖跳过战斗、回放和重复结算写回，箭捆耗尽、套装、图鉴成就、苗圃、祭品与 MOD-13 锁位仍待验。

## 退出与借包

- MOD-10 使用[主线同三套件](2026-12-17-mod10-a2.md) test_mod_10_wiring、test_run_state、test_save_reliability_173。以上轮 observe.py 生成的 loop10.gd 为模板，在并列的 g10 外执行 watch.py，运行 `--headless -s <loop.gd> -- test_qa48_`，CLEAN=0/1。每组两轮 542 项通过，退出 0。坏 JSON、未来版本、缺章节和回退为预期负例。原组对象 71859 → 137454，退出 3826 资源。追踪并释放仍活的临时局后 2602 → 2602，仍有 632 资源、分配器及 RID 残留。不能判退出干净。
- [MOD-16 #1837](https://github.com/oZlUche/packsoudc/pull/1837) `3ab206576`，沿[上轮 observe.py](evidence/2026-12-17-qa-canteen-route/observe.py.txt) 的 loop16.gd、test_qalife 原双套件和清理对照。两组各 214 项通过退出 0，均残留 5552 资源，与上轮同口径一致。test_qa48cfg 首版比较字符串与布尔触发探针脚本错误，虽退出 0 不采信。按类型区分后空宿主、空设置、旧值与开发覆盖 18 项通过，退出 0。未改变归还规则。

未运行阶段全量、真人体验或实机。MOD-18 尚待实窗接线。未合并任何开发或修复候选。
