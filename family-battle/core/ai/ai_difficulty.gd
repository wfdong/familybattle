class_name AiDifficulty
extends RefCounted

enum Level { NONE = -1, EASY = 0, NORMAL = 1, HARD = 2 }

const LABELS := ["Easy", "Normal", "Hard"]
const DESCRIPTIONS := [
	"A slower opponent that makes more mistakes.",
	"A balanced opponent with quicker decisions.",
	"A stronger opponent with faster, more accurate play.",
]


static func valid(level: int) -> bool:
	return level >= Level.EASY and level <= Level.HARD


static func display_name(level: int) -> String:
	return LABELS[level] if valid(level) else ""
