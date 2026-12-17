# 行动选单恢复后的设置与升级牌配测

主 Codex 定向核查，Godot 4.7.1 stable a13da4feb，临时副本，独立用户目录。**MOD-47 的行动设置在模块缺席时被清空。** 常规套件分别通过，未覆盖跨版读写。本次只测候选，未测正式存档、完整一局、界面、真人操作及全量回归。未见测试工具错误。缺少模块时拒绝依赖它的新操作是预期负例，恢复后擅自重开偷取是实际问题。

## 基线和复现

1. 取 [#1888](https://github.com/oZlUche/packsoudc/pull/1888) `21f97939094734441ee7655946d73fe5b379554d`（代码 `16839174e`）的 assets、core、data、project.godot、tools、tests、ui 到同一临时父目录下的 abs 和 full。仅 full 叠加 [#1856](https://github.com/oZlUche/packsoudc/pull/1856) `a7f159cd49ccab660bd8b9a57a8c188c7689979d` 的 core/run/mod_30、tests/run/test_mod_30_*、core/run/faith/p07_action_choice 和 p07_action_choice_practice 脚本及 UID。两边分别执行 `godot --headless --path 目录 --import`。退出均为 0。
2. 两边均写入以下 probe60.gd。依次从 full/start、abs/absent、abs/again、full/restore 启动独立进程，命令为 `godot --path 目录 --headless --script res://probe60.gd -- 步骤名`。只在临时父目录传递 switch.json。

```gdscript
extends SceneTree
func _initialize() -> void:
	var step := OS.get_cmdline_user_args()[0]
	var path := ProjectSettings.globalize_path("res://../switch.json")
	var c := Mod47Config.from({"action.steal": false, "rest.refill": false, "future": {"v": 9}})
	if step != "start":
		c = Mod47Config.from_dict(JSON.parse_string(FileAccess.get_file_as_string(path)))
	var d := c.to_dict()
	print(step, " present=", c.ready30(), " steal=", c.on(&"action.steal"), " rest=", c.on(&"rest.refill"), " unknown=", d.unknown, " mod30=", d.mod30)
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	quit(1 if step == "restore" and c.on(&"action.steal") else 0)
```

3. 期望恢复后偷取、休息补次仍关闭。实测缺席后首轮就丢失 mod30 快照。Mod47Config.from_dict 未加载缺席侧，to_dict 写出空表，恢复时用默认值。对照的补次保持关闭。JSON 数字 9 读为 9.0，未据此判断 Variant 类型保真。

```text
start present=true steal=false rest=false unknown={ "future": { "v": 9 } } mod30={ "version": 1, "keys": { "action.escape": true, "action.steal": false, "action.ambush": true, "action.feint": true }, "unknown": {  } }
start exit=0
absent present=false steal=false rest=false unknown={ "future": { "v": 9.0 } } mod30={  }
absent exit=0
again present=false steal=false rest=false unknown={ "future": { "v": 9.0 } } mod30={  }
again exit=0
restore present=true steal=true rest=false unknown={ "future": { "v": 9.0 } } mod30={ "version": 1, "keys": { "action.escape": true, "action.steal": true, "action.ambush": true, "action.feint": true }, "unknown": {  } }
restore exit=1
```

## 原套与配套验证

命令均为 `godot --headless --path 目录 --script res://tests/run_tests.gd -- 套件名列表`。下两组升级配测分别另建临时副本，从 [#1859](https://github.com/oZlUche/packsoudc/pull/1859) `53e42e932ec24a9e5e3c91a06ae2a34b9ab2009b` 取 core/run/mod_31、tests/run/test_mod_31_* 和 core/run/faith 下 p07_action_ledger、p07_action_ledger_cards、p07_action_ledger_practice 及 UID。仅证实原套同版可运行，未验证尚未编写的跨模块接线。

| 副本 | 套件及断言 | 通过 | 退出 / 跳过 |
|---|---|---|---|
| full | test_mod_47 73、test_mod_30 57、test_mod_31 66、test_layering 12 | 208 | 0 / 0 |
| abs | test_mod_47 26、test_layering 12 | 38 | 0 / 0 |
| [#1874](https://github.com/oZlUche/packsoudc/pull/1874) `cfe03022c8dbe707f82be82d9235b69b303eb80f` + MOD-31 | test_mod_41 31、test_mod_31 66、test_layering 12 | 109 | 0 / 0 |
| [#1892](https://github.com/oZlUche/packsoudc/pull/1892) `5fc352eb89f1626a12950f85e756b8bfdae18abd` + MOD-31 | test_mod_38 31、test_mod_31 66、test_layering 12 | 109 | 0 / 0 |

[原单与补验要求](../../collaboration/qa/未解决区/QA-Entrust-Coverage.md#choice-restore)
