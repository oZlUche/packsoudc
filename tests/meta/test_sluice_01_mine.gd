## SLUICE-01：沉根矿井三档各 200 个种子的闸（检查在 test_sluice_01.gd）
extends RefCounted

const S := preload("res://tests/meta/test_sluice_01.gd")


static func run_small(t: TestCase) -> void:
	S.sweep(t, &"sunken_mine", &"small")


static func run_medium(t: TestCase) -> void:
	S.sweep(t, &"sunken_mine", &"medium")


static func run_large(t: TestCase) -> void:
	S.sweep(t, &"sunken_mine", &"large")
