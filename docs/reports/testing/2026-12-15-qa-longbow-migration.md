# 长弓旧档跨版本补料、出售与重载

main `7c8bfecce` 下发[金档任务](../../collaboration/推进/P05-3-gold.md)时，金档分支仍为紫档 `ae7416a2b`。本轮补查白绿版 `59b526cad` 写盘后由紫档读取的组合。复用[上次全量](2026-12-15-qa-b10.md)，未重复探索或模拟开金。

## 步骤与对照

Godot 4.7.1 stable a13da4feb，隔离 HOME，分别从两版目录执行 `godot --headless -s <临时写档探针>` 和 `godot --headless -s <临时读档探针>`，均退出 0。使用同一组独立局外档，无项目脚本修改。

1. [白绿版写档](evidence/2026-12-15-qa-longbow-migration/white.txt)。用 flow_support 创建三份 GameFlow，加载实际科技和配方，smithy 科技 1 级派生铁匠铺 2 级。起始各 10000 金、10000 尘。first 和 sold 按 smith_longbow 配齐实物，用 forge 首制，sold 再 sell_item 卖掉原件。lit 只调用 light_codex。每档另存一根铁木枝。
2. [紫档连续三读](evidence/2026-12-15-qa-longbow-migration/purple.txt)。每次新建 GameFlow，MetaSave.read 传入 GameFlow.load_techs()。记录顺序为金、尘、首制、图鉴、铺级、发现、带出、仓库各件的 UID、定义、数量及状态。九次均尝试标准纯尘提交，全部因未探索拒绝，所列字段未变。
3. 前两次读档还用原 forge 接口指定 fine_fur、rope_coil、ironwood_branch 各补一件。首制档预期用掉唯一铁木枝，下一次同请求缺一根，不能再扣。第二次读后出售新件 UID 7，立即重复出售，保存再读。仅图鉴档不出售。

| 初始条件 | 补料与重复提交 | 第三读金、尘 | 仓库 |
|---|---|---|---|
| 保留首制长弓 | 扣 60 金、125 尘一次，再次缺料 | 9970、9875 | 仅原件 UID 5 |
| 首制原件已售 | 同上 | 10060、9875 | 空 |
| 仅图鉴点亮 | 两次均要求先真料首制 | 10000、10000 | 仅原铁木枝 UID 1 |

两份有首制权益的档各售新件得 90 金，重售返回 −1。已售原件未恢复，保留的原件未被误售。未复现首制权益丢失、图鉴越权、重复扣款或复制。该组合未评估全市场套利。

首轮工具仅写派生铺级，读回 1 级，提前触发等级拒绝。核对 [TechFacility](https://github.com/oZlUche/packsoudc/blob/ae7416a2b/core/meta/techs/tech_facility.gd) 后改在旧版写入科技并重新生成三档，新版未手补等级。正式采集无脚本错误，未覆盖真人、实机和金档正式配置。
