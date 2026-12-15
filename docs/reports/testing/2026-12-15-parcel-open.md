# P06 · 开启遗失包裹的第一次可玩验证

2026-12-15，主 Codex。对照 [C5～C12](../../collaboration/推进/P06.md) 与[上一轮预验](2026-12-15-parcels-r2-core.md)。按图结算普通样本、选点模块可交接。两条开启分支分别验证，**一线所测版本已引入 4A，尚未引入 4B**。本次没有合流或阶段放行。

## 运行条件和结果

Linux，Godot `4.7.1.stable.official.a13da4feb`。按提交归档资源、脚本、数据、项目文件、测试、工具和界面，各自隔离 HOME、XDG 目录和 TMPDIR。复用导入缓存，均先执行 `godot --headless --path . --import`，退出 0。下表均用 `godot --headless --path . --script res://` 加所列脚本和参数。

| 版本 | 脚本和参数 | 亲测结果 | 退出码 |
|---|---|---|---:|
| [3 r2](https://github.com/oZlUche/packsoudc/pull/1454) `94b846a8de4a562e61f72a9711ada3f0a724c179` | `tools/p06/parcel_sample.gd -- <隔离目录>/sample.json` | created，8 条、10 件 | 0 |
| [4B](https://github.com/oZlUche/packsoudc/pull/1464) `00778f97839c5ce4c303cd896ee6ba8e54cd9a98` | `tests/run_tests.gd -- /test_p06_parcel_open` | 114 项，中途版本 | 0 |
| 4B `bcff219657cc9ca4483afafb8c045cb0ad3b4b70` | `tests/run_tests.gd -- /test_p06_parcel_open` | 117 项，替代上行 | 0 |
| [4](https://github.com/oZlUche/packsoudc/pull/1466) `98877242d3a9093353ce3454a6767df638e867a0` | `tests/run_tests.gd -- /test_p06_parcel_trip` | 远征 75 项、界面 18 项 | 0 |

三个定向测试进程均跳过 0。最新两版共 210 项断言，不能按两个模块已经串联解读。

### 独立检查的路线

- **C5**。对比 `d0d26b5ef`，3 的游戏逻辑未变，只改了 UID 注释。用 free_mode 种子 1 合成地面物品并触发失败，与[开发样本](https://github.com/oZlUche/packsoudc/blob/94b846a8d/docs/reports/testing/evidence/2026-12-15-p06-3-r2-parcels/parcel_sample.json) 用 jq 对照，退出 0。两份各自的原件键唯一、前缀对应本次事件、暂存 UID 为 0。去除事件号、键的事件前缀及时间后完全相同。两只皮革包保留不同键，三份大地结晶（`earth_crystal`）为一摞。数量只描述此样本。
- **C6**。[4A 交件](https://github.com/oZlUche/packsoudc/blob/1af31bd72/docs/collaboration/推进/工作中/claude-2/P06-4A-r2.md) 相对 `acf012d8d` 仅补文档。核对一线引入的选点实现和测试与其一致，沿用上轮 63 项。新跑[远征套件](https://github.com/oZlUche/packsoudc/blob/98877242d/tests/run/test_p06_parcel_trip.gd) 在失败后以种子 10～13 换尺寸连续四趟不开撤离，原包不变。种子 20 开启，实物总数相同，局外删除、局内容器落盘，零取撤离。种子 21 无旧包。另测读档不换点及无合法点再败覆盖。地图由游戏生成，定位用 stand_on 和访问状态，结局为强制撤离或失败，未逐步走图。
- **C7、C8 部分**。[界面测试](https://github.com/oZlUche/packsoudc/blob/98877242d/tests/ui/test_p06_parcel_trip_ui.gd) 以单一物品样本调用节点操作，检查中英文确认文字和按钮、不显示该物名，发出取消信号后可再开，确认后进容器。种子 60 用库存接口转一件到地面再败，该件在新包，未拿余物不在。未验证进背包后拆堆、托付或处置。4B 另用构造数据验证取消、连点、重访、容器缺失、错图、换趟、重复键及 JSON 往返。新版区分过期窗口拒绝和同趟异事件凭据冲突暂缓。其 committed 只模拟身份变化，重复查看不代表真实取物。
- **C10 部分**。种子 40 分别给局外、局内档缺失目录，预期拒绝，旧包留存，无可见容器，恢复路径后可开。种子 50 开完后人为写回旧局外档，再继续，能补完删除并保留容器。未模拟真实断电、回滚再次失败或损坏容器。与战败结算失败是两条路径。

### 需处理与未测

- **引用检验线**。[旧档已售物被重新纳入可领取包](https://github.com/oZlUche/packsoudc/pull/1454#issuecomment-7744376305) 见[两组实档](2026-12-15-qa-parcel-upgrade.md)，旧进程输出后异常退出 134，新版两次读盘结果一致，未证明重复入库。按 [Switch](../../collaboration/qa/未解决区/QA-Recovery-Switch.md) 暂停不明来源迁移。原件完整性与异常恢复见 [Identity](../../collaboration/qa/未解决区/QA-Recovery-Identity.md)，战败写盘见 [Ledger](../../collaboration/qa/未解决区/QA-Loss-Ledger.md)，混合冲突沿用 [Conflict](../../collaboration/qa/未解决区/QA-Loss-Conflict.md)。
- **工具及日志**。样本退出有 9473 个 ObjectDB 实例和 4200 个资源清理提示。4 的 headless 测试退出有 43678 个实例、5398 个资源及 PagedAllocator、RID 清理日志。未见脚本错误，未核定清理日志成因。3 和 4A 开发者分别报告全量及快速档退出 1，归因为 bake.gd 三条警告，未计为独立回归通过。
- **未覆盖**。4 与 4B 真实合流、自然走图、搜索顺序、协会调查及结案、异包无泄露对照、满包与中英文三档自动图形留待接入。C1～C4、C9、其余 C8/C10～C12、P05 合流、完整回归均未在此轮验收。真人及实机另列待统一验证。
