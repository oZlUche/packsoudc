# T27、MOD-02 子窗输入与模块测试退出对照

检验基线 `7ec8fab9c`，Linux Godot `4.7.1.stable.official.a13da4feb`。每个版本独立导出，单次进程独立 HOME。五次无头导入均退出 0。大字号，图形用 Xvfb 1920×1200、gl_compatibility 和 Dummy 音频，驱动不支持切换 V-Sync。[日志摘录](evidence/2026-12-17-qa-module-input/results.txt) · [观察脚本](evidence/2026-12-17-qa-module-input/input.py.txt)。同覆盖的多次观察不累计。

## QA-Trial-Viewport

**T27 [#1796](https://github.com/oZlUche/packsoudc/pull/1796) 两处原问题独立通过。** 基于 64db5635b，代码 976c9992e，复测头 49cef79a3。与[旧版](2026-12-17-qa-input-safe.md)同筛选，保留原事件和断言，新增四项开窗校验。仅由主线决定合回。

- 套件用 `godot --headless -s res://tests/run_tests.gd -- /test_p07_trial_casework.gd`，图形将 --headless 换为上述渲染与音频参数。各 923 项。回放用 `godot --headless -s res://tools/p07/p07_trial_casework.gd -- --replay --lang=zh`，图形改英文加 --size=1280x1000。各 27 步零差异，开窗、选份数与关闭后焦点符合预期。四次均退出 0，无变换错误。
- 在临时目录对 g1796、g1787 运行观察脚本。T27 无头筛选 test_qa_trace，887 项，英文 trace.gd 回放 27 步，分别观察 8 和 4 次按下或释放，1180×740，行列式 1，退出 0。负例仅禁用两处恢复，test_qa_negative 失败 4/887，中文 negative.gd 回放 2/27 步不符，均退出 1，保留 8、4 条变换错误，符合预期。
- 本轮只验原缺陷。此候选按变换有效性决定是否恢复，未显式限定无头模式，未模拟图形驱动异常退化。后续共用辅助依 [#1799](https://github.com/oZlUche/packsoudc/pull/1799) 专验保持窄窗和拒绝无效变换，不将其算作本次覆盖。

**MOD-02 [#1787](https://github.com/oZlUche/packsoudc/pull/1787) 两处无头验证待修。** 头 e5b4731a2，代码 ba77d580d。测试副本仅在 push_input 前打印事件、窗口大小和变换行列式。图形与无头均通过 1254 项，不能凭退出码放行无头输入。

| 入口 | 无头观察 | 对照 |
|---|---|---|
| tests/ui/test_p07_bag_plan.gd:58，筛选 test_qa_trace | 8 次 1×1、行列式 0，8 条错误 | 图形 1180×740、行列式 1。无头 test_qa_size 设置设计尺寸后 1254 项，无错误 |
| tools/p07/p07_bag_plan.gd:208，--replay --lang=zh | 24 步零差异，4 次 1×1、行列式 0，4 条错误 | 仅在打印前设置 _w.size=W.DESIGN 后 24 步零差异，无错误 |

上述 MOD-02 运行均退出 0。回放复用 input.py 的 trace 函数，传入工具原文和变量名 _w。尺寸对照仅用于定位，修复仍须结合父视口，保留真实按下、释放与焦点。未改游戏输入。

## QA-Entrust-Coverage

**临时局未释放是测试增长的重要来源。** 下表是同进程每轮结束等待五帧时 Performance.OBJECT_COUNT 的读数，不是退出时残留数量。按运行器执行原方法，保留原断言。观察组只加弱引用，清理组在本轮断言都结束后的第 3 帧对仍存活的被观察局调用 dispose()。只操作独立测试副本。

| 范围 | 第 1 轮 | 第 2 轮 | 第 3 轮 | 结果 |
|---|---:|---:|---:|---|
| MOD-01 单文件，观察 | 40262 | 73981 | 107700 | 114 项，退出 0，退出时 ObjectDB 105359、资源 4200 |
| MOD-01 单文件，清理 | 2544 | 2544 | 2544 | 114 项，退出 0，无退出错误 |
| main 模块和面板，原套件 | 34927 | 56841 | 78736 | 921 项，退出 0，退出时 ObjectDB 76938、资源 5529 |
| main 模块和面板，观察 | 34951 | 56855 | 78751 | 921 项，退出 0 |
| main 模块和面板，清理 | 13030 | 13051 | 13066 | 921 项，退出 0，仍有 ObjectDB 11278、资源 5538 和图形清理错误 |

- [MOD-01 #1785](https://github.com/oZlUche/packsoudc/pull/1785) 交件 fc04b16e4，对比 aae1058ed 的 core 和 tests 只增 UID。test_mod01_protection.gd 每轮跟踪 46 次，44 个弱引用在检查点仍有效。按原第 30、86、244 行分别 27、1、16 个。清理后增长消失。宽筛选 test_mod01 还因用例标题包含该串选入 test_p06_parcel_trip.gd，不能把宽筛选的 125 项和残留都算给新增文件。
- main 的运行、界面和测试同 df2d6ca13。test_run_modules.gd 每轮选取 13 个局，9 个仍存活，来自第 60、99、114、149、195、214、420、428、435 行。清理后相同三轮的对象增量从 43800 降至 36，仍须核对资源退出。建议各测试结束和提前返回时释放自己创建、已不再使用的局，覆盖重启前后各实例。不在生产代码统一清空资源，也不删写失败和重复结算检查。
- 进一步拆分图形套件。清理后的 test_run_modules 单跑三轮对象均 2615，786 项退出 0。仅跑 test_module_settings 三轮为 12890、12901、12929，135 项退出 0，仍报 ObjectDB 11180、资源 5450 及纹理等错误。面板路径可独立触发退出问题，未定位到单个控件，不能据此认定正式游戏泄漏。

### 复现

以 gbase、g1785、g1799 分别放置 ea5163fb6、fc04b16e4、7ec8fab9c 副本。先执行 [repeat.py](evidence/2026-12-17-qa-module-input/repeat.py.txt)，以生成的 loop对应版本.gd 替代 tests/run_tests.gd。无头筛选 test_p06 test_settings 或 test_mod01，主线图形筛选 test_run_modules test_module_settings。然后执行 [observe.py](evidence/2026-12-17-qa-module-input/observe.py.txt)，改用 obs对应版本.gd，筛选 test_qa_observed，主线合跑时追加 test_module_settings。QA_CLEAN 分别为 0 和 1，日志名最后一位对应开关。观察时以弱引用检查每轮末仍存活的样本，不对其他进程或生产存档操作。

### 旧套件基线与边界

- test_mod01 宽筛选三轮 375 项通过，退出 0，对象 78198 → 149852 → 221506。退出时 ObjectDB 219165、资源 4201。
- 同组旧入口 test_p06 test_settings 在 ea5163fb6 和 fc04b16e4 均选入 11 个套件，候选含三份旧测试的适配。两边连续三轮均在第三轮触及 210 秒超时，退出 124，不能计通过。前两个检查点分别为 155586 → 297167 与 155591 → 297176，增量 141581 与 141585。旧基线已存在近似增长，不能将全部残留归因于新开关。另以原运行器单轮补取正常退出数据。
- 单轮两边均通过 843 项，退出 0。基线退出 ObjectDB 153814、资源 6176，候选 153842、6177。写档失败与拒绝重复结算均来自 run_write_fail 预期负例，退出清理错误另计。所有完成汇总的套件均跳过 0、框架未覆盖 0。两次超时没有最终汇总。
- 未做正式长局、真人体验或实机验证。P05-7 #1601 仍为 360af4397，未收到新最终候选，不重跑全量，不作阶段放行。
