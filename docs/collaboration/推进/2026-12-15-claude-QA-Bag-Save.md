# QA-Bag-Save · 异常存档不再扩大普通搜索来源（修复线）

记录 [QA-Bag-Save](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/未解决区/QA-Bag-Save.md) · 2A 候选 [#1442](https://github.com/oZlUche/packsoudc/pull/1442) `7e2ac7df1` · 修复分支 `fix/QA-Bag-Save` → `collab/p06-2a-bag-access-r1`。与 [QA-Bag-Access](2026-12-15-claude-QA-Bag-Access.md)（#1459）分开。

## 原因

`RunState.read_p06_bags` 读局内存档的放行名单时只检查格式（键是非空字符串，值是 0～4 的整数），不看名单里是什么。`SearchSession.candidates` 又把名单里任何有定义的 id 追加回普通池。结果改过的存档可以把刹那、独有的旧背包放进普通搜索，也可以把信使背囊改到 4 档。

## 改了什么

- `P06BagAccess.read_snapshot(raw, items, r = rules())`：存档名单只认配置 `search_ids` 里的包，且须是包、不是独有物，档位须等于配置的 `search_tier`。
  - 格式不对、名单外、档位不符、库里没有、配置本身有错，任何一项不认，整份都不认，这一局不放行。
  - 名单内的子集照认，只会少放行，不会扩池。
  - 不看开关：合法开局快照在来源关掉后照样读。
- `RunState.read_p06_bags(raw, sample, items)` 改为调用上面的函数。从 `from_dict` 传入 `s.items`。
- `SearchSession.candidates`：显式放行只收非独有的包，与 `search_tiers` 同一条规则，作为兜底，防止别的入口硬塞。
- `tests/run/test_p06_bag_access.gd`：原断言要求名单外的 `lone_king_pack` 被认下，这正是缺陷本身，改为整份不认。

## 测试

新套件 `tests/run/test_qa_bag_save.gd`，共 40 项：

- `run_tampered_lists`：按记录步骤操作，用种子 1 的构筑样本局，经 `to_dict` 改名单、JSON 往返、`from_dict`，在普通点 5 指定会话种子 404 / 322 搜第一次。覆盖的改法：加刹那、加旧背包、信使背囊改 4 档、加 P04 孤王行囊。期望名单整份不认、再存档不写回、会话不放行新包（P04 两包照旧）、搜不出刹那和旧背包。对照组：合法快照往返照旧、关掉来源后读照旧、缺键的旧局不补开。
- `run_snapshot_rules`：覆盖合法、开关关、子集、各类非法项、配置有错、没有道具库。
- `run_candidates_guard`：在 `p_tier` 硬塞刹那和旧背包，它们不进候选，600 次抽取 0 次。

| 命令 | 结果 |
|---|---|
| 导入 / `tools/check_scripts.gd` | 退出 0 / 1366 个脚本无解析错误 |
| `-- test_qa_bag_save` | 40 通过 |
| 变异：读法换回只查格式，候选去掉兜底 | 16/40 失败。种子 404 搜出 `chana`，种子 322 搜出 `travelers_old_pack`，与记录一致。见 [mutation_old_read.txt](evidence/2026-12-15-qa-bag-save/mutation_old_read.txt) |
| `-- test_p06_bag_access`（含界面） | 169 通过 |
| `-- test_p06` / `test_node_events` / `test_p00` | 377 / 253 / 229 通过 |
| `tools/warnings.sh` | 除 bake.gd 旧 3 条外 0 条 |

## 留给主 Codex 与排查线

- 配置日后若改名单或档位，旧局里按旧配置记下的快照会整份不认，那一局只是不放行，不会出错。若要兼容，需要按配置版本记录快照，届时再定。
- 真实行走、多次存读和中英界面由排查线补验。
