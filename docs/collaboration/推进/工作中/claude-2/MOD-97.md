# MOD-97 · 营地补箭报价与实付核对（claude-2 认领）

- 卡：[MOD-97](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/发布/模块化核查与分批改造.md#m97)，r1
- 线：claude-2
- 会话标记：`dabe7f4dd27b`
- 认领时间：2026-12-18T02:45Z
- 基线：`cdf45afab27acacf718c587d548c31f55b5d5f6d`（MOD-05 #1797）
- 分支：`collab/mod-97-arrow-quote-r1`，草稿 PR 回 `collab/mod-05-camp-r1`，候选，勿合并
- 临时配测：无（独立起步）。
- 写入范围：本记录、同级 `MOD-97-evidence/`、新增 `core/run/mod_97/`、`tests/**/test_mod_97_*`、`tools/mod_97_*` 与对应 UID。
- 接线人：一线（正式宿主、共享存档、双语）。
- 余量：本卡后 MOD-104（待接 1）。

## 交件记录

- 代码：`core/run/mod_97/mod97_arrow_quote.gd`（Mod97ArrowQuote）；测试 `tests/run/test_mod_97_arrow_quote.gd`；工具 `tools/mod_97_arrow_quote.gd --table`；证据 `MOD-97-evidence/`（table.md、calls.md）。
- 做法：报价走原 arrow_quote（补箭键与铁匠铺资格照旧），凭据绑这捆的 UID、种类、剩几支、满几支、集市单价、钱数与补箭键/设施状态；确认时重查开关、资格、这捆还在、各项一致、余额够，过了才调一次原 refill_arrows，核实扣 = 报价并补满。拒绝不扣钱、不动箭、不记请求号；同一请求号成交后重发只回原结果。不改 GameFlow、Fletching、价格规则与 MOD-05 文件。
- 覆盖：照报价确认、同号重发、换袋（A 凭据补 B）、报价后这捆没了、余量变化、已满、单价变化（price_mult ×2 → 新报价再付）、报价后花钱不够再补足同号成交、关补箭拒绝且存档不变、重开后旧凭据照付一次、关锻造补箭照常、关补箭锻造照常（真配方 smith_shortsword）、铁匠铺设施未开按原资格拒绝、两轮存读（MetaSave 读回 + JSON 凭据 + 回执 to_dict/from_dict）不重复扣款、缺服务拒绝。
- 命令（Godot 4.7.1）：`test_mod_97 test_mod_05 test_fletching test_layering` 340 项通过，退出 0（本卡 50）；工具 `--table` 退出 0，随机流、物品编号、user:// 不变。
- 未覆盖：正式入口与界面（一线接线）；「全部补满」refill_all_arrows 不在本卡范围，照旧。

### Codex 问题

1. 余额核对按「确认时余额 ≥ 报价」，报价后花了钱但仍够时照常成交，不算过期。是否要求余额与报价时完全一致？
2. 凭据带补箭键与铁匠铺资格的当时状态：关掉再重开后，旧凭据各项又一致，照付一次。是否应改为关项即作废旧凭据（需重新报价）？
3. 「全部补满」是否也要同样的整单凭据（各捆 UID + 钱数），另开一卡？
