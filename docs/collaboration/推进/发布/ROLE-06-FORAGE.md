# ROLE-06-FORAGE · 园丁就地取材

Claude Desktop 指定 claude-1，MOD-525 交件后领。基线 `b333a6a27a01dba382322c2d6ffff798ffed5d93`，唯一分支 `collab/role-06-forage-r1`，候选草稿回 main 供 API 集成负责人取件。先推认领记录并回读。[范围占位](https://github.com/oZlUche/packsoudc/commit/2d906c3e6656bcad95a6e9c0b6c14e6bba23ab9c)

[园丁第四轮设计](../../../plans/2026-12-18-gardener.md)规定苗圃开放并首次播种解锁角色。园丁自备行装，首个成功搜索至少有一件可播种作物。已有合法作物则不补发；遇敌中断不消费保底；同节点深搜、回访和读档不再发；按普通占格、价值及撤离入仓。

Desktop 可新增 `core/run/roles/gardener_forage.gd`、`tests/run/test_gardener_forage*.gd`、对应 UID 与本线本卡记录。交首次成功搜索规则、合法作物筛选、首次状态及接线契约。复用普通实物。原搜索、掉落池、存档和角色注册只读。旧园丁候选 #1626、#1832、#1932、#1948 只读参考与新版相符的部分。

API调动分配负责角色数据、解锁、搜索提交点、续玩和正式 main 集成。Desktop 交候选、设计条目、完整头 SHA、入参、返回状态和正负样本。验收路径从首次播种到出征、搜索、取货、续玩和撤离入仓，核对中断后再搜、已有作物、深搜、非园丁和旧档。形成正式闭环并满足必需检查即合入，独立验收并行。后续移栽、料理、留种与卡牌逐项交付。
