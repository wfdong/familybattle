class_name FishingConfig
extends RefCounted

const START_USEC := 3_000_000
const MATCH_USEC := 45_000_000
const MIN_BITE_USEC := 800_000
const MAX_BITE_USEC := 2_500_000
const FEEDBACK_USEC := 500_000

const NAMES := ["Redfin", "Rainbow Trout", "Snapper", "Murray Cod", "Golden Fish"]
const POINTS := [50, 100, 150, 200, 300]
const WINDOWS := [1_800_000, 1_300_000, 1_000_000, 800_000, 650_000]
const CUMULATIVE := [35, 65, 85, 97, 100]
const COLORS := [
	Color("#f27865"), Color("#a68ad5"), Color("#ff9d82"), Color("#8ab19a"), Color("#ffd36b"),
]


static func fish_for_roll(roll: int) -> int:
	for index in CUMULATIVE.size():
		if roll <= CUMULATIVE[index]:
			return index
	return CUMULATIVE.size() - 1
