## MOD-603 原生成器的记录子类：一步不改，只在每次 build 之后记随机状态与图。只对「副本证明能结束」的配置调用（副本没在只剩原类型处停过）
class_name Mod603Probe
extends RingMapGenerator

## 每次尝试：{seed, built, state, dict}
var tries: Array[Dictionary] = []


func build(cfg: Resource, rng: RandomNumberGenerator) -> MapGraph:
	var sd := rng.seed
	var g := super(cfg, rng)
	tries.append({"seed": sd, "built": g != null, "state": rng.state, "dict": g.to_dict() if g != null else {}})
	return g
