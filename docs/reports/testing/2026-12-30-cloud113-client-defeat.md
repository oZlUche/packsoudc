# 云端113 · 正式战败路径与退出对照

开发自测基线为 main `dad8177966a35be925e2be56f6ea4a0bb565ec52`。[正式集成 #3735](https://github.com/oZlUche/packsoudc/pull/3735) 的合并 SHA 为 `ac9beb4a4cc46133bb229d26f624cca0a03229c0`。相比该版本，本次主线把分拣预览改为一档一行，并更新了打捆展开规则。分拣的容量和同趟种子计算未变。[独验草稿 #3737](https://github.com/oZlUche/packsoudc/pull/3737) 的正式选牌、跨图读回与撤离分段通过，临时战败场景退出 134，完整自然核心胜利未覆盖。

## 本轮开发自测

磁盘满曾导致沙箱不能启动。移除了本次重复抓取、对象清单与原包逐项一致的 Git 包，以及旧隔离副本可再生的 Godot 导入缓存。新副本只从基线导出项目运行目录，Godot 4.7.1 隔离导入成功。运行前用 seccomp 拒绝 socket、connect 和 io_uring_setup，使用独立临时档。导入监听失败符合断网预期。

```text
godot --headless -s res://tests/run_tests.gd -- /test_cloud_role_defeat.gd /test_cloud_role_entry_settlement.gd /test_cloud_sort_link.gd /test_sort_85.gd
213 passed / 4 suites / 0 skipped / exit 0
```

| 范围 | 结果 |
| --- | --- |
| 四角色正式出征与撤离 | 布鲁图斯取货、占星师改星、机关师传动入口和拾荒者拆分从正式角色页面出征并验证。定向放到真正的免费撤离点，带出的对照物均恰好一件。51 项通过。 |
| 四角色战败结算 | 同一正式角色入口，定向触发限时失败。核战败归属、测试物品判失、清档及局外局数和败数只记一次。63 项通过。 |
| 拾荒者分拣、存档与连图 | 两套件共 99 项通过。种子 5、7、11 蓝档每摞从 3、3、2 分别保持到第二图。第二层使用固定选牌候选检验结算。 |

## 客户端战败探针

实例化正式 `ui/game/game.tscn`。种子 2、小图、难度 3，分别用拾荒者和布鲁图斯从正式出征页进入。拾荒者直接给一层「压舱货」和「分拣装箱」以限定场景。两组都只保留包体和对照绷带，定位到核心相邻格，再从正式行走入口踏入核心 0。等待客户端实际挂载战前和战斗叠层，再调用屏上开战和继续按钮对应的方法。两局均由真实战斗产出负场且未清核心。从正式结算屏回营后，局数及败数各增一次，对照绷带判失，局内档已清除。

```text
BATTLE_LOSS role=brutus core=0 boss_cleared=false
RESULT_DONE role=brutus deaths=1 uid=4
CLIENT_EXIT role=brutus
exit 0
BATTLE_LOSS role=scavenger core=0 boss_cleared=false
RESULT_DONE role=scavenger deaths=1 uid=3
CLIENT_EXIT role=scavenger
exit 0
```

初版探针对行进路径和背包底格的前置假设有误。改用同一核心相邻格并保留包体后，两个角色均成功进入实战。同步直调回放过早时界面尚未挂载，最终探针等待正式客户端屏就绪。以上探针问题不计为玩法失败。Godot 退出仍报 ObjectDB 和资源残留，但最新主线的两个客户端进程均退出 0，未复现独验临时场景的 134。

本轮仍未覆盖原临时场景的退出条件、图形客户端的窗口关闭与由自然首领胜利串到第二图的完整路线。保持独验分段通过的结论及原回执，未扩大修复写域，也未进行模型调用。
