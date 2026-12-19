# MOD-515 证据

基线 6dd4aa4b3。P0 / P1 / P2 = ale / arrows / bandage；--fixed 时首轮固定件为 bandage。命令：`godot --headless --path . -s res://tools/mod_515_scripted_finds.gd -- ...`。

| 参数 | 退出码 | 逐次结果 |
|---|---|---|
| `--rows=P0|P1,P2|P0 --seed=11 --fixed` | 0 | k0 script：['ale']（对照 ['gilded_goblet', 'bandage']），新 1，节点 1，只耗遭遇 是<br>k1 script：['arrows', 'bandage']（对照 ['beast_haunch']），新 2，节点 2，只耗遭遇 是<br>k2 script：['ale']（对照 ['felling_axe', 'club']），新 1，节点 3，只耗遭遇 是<br>k3 random：返回空（对照 []），新 1，节点 3，只耗遭遇 否 |
| `--rows=P0,nope,P1|nope|_|P0 --seed=5 --fixed --times=4` | 0 | k0 script：['ale', 'arrows']（对照 ['vegetable_soup', 'arrows', 'bandage']），新 2，节点 1，只耗遭遇 是<br>k1 random：['arrows']（对照 ['raw_salt', 'siege_hammer']），新 1，节点 2，只耗遭遇 否<br>k2 random：['raw_salt', 'siege_hammer']（对照 ['mainspring']），新 2，节点 3，只耗遭遇 否<br>k3 script：返回空（对照 []），新 2，节点 3，只耗遭遇 否 |
| `--rows=~|P1 --seed=13 --fixed --times=2` | 0 | k0 random：['smoked_fish', 'ration', 'bandage']（对照 ['smoked_fish', 'ration', 'bandage']），新 3，节点 1，只耗遭遇 否<br>k1 script：['arrows']（对照 ['nail_keg']），新 1，节点 2，只耗遭遇 是 |
| `--rows=P0|P1 --seed=21 --fixed --detached --times=2` | 0 | k0 random：['fowl_wing', 'bandage']（对照 ['fowl_wing', 'bandage']），新 2，节点 0，只耗遭遇 否<br>k1 random：['thunder_plume']（对照 ['thunder_plume']），新 1，节点 0，只耗遭遇 否 |
| `--rows=P0 --seed=11 --off --times=1` | 0 | k0 -：['ale']（对照 ['gilded_goblet']），新 1，节点 1，只耗遭遇 是 |
| `--rows=P0` | 2 | `M515 bad_arg` |
| `--seed=1` | 2 | `M515 bad_arg` |
| `tests/run_tests.gd -- tests/run/test_mod_515_scripted_finds.gd` | 0 | 通过 49 项断言 |
