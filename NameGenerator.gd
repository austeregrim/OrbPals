extends Reference

const SINGLE_ONSETS = ["B", "D", "F", "G", "J", "K", "L", "M", "N", "P", "R", "S", "T", "W", "Z"]
const SOFT_BLENDS = [
	"Bl", "Br", "Ch", "Cl", "Cr", "Fl", "Fr", "Gl", "Gr",
	"Pl", "Sl", "Sn", "Sp", "Tr", "Sk"
]

const VOWELS_GRUBBY = ["a", "i", "o", "u", "u", "o"]
const VOWELS_SLINKY = ["a", "i", "o", "u", "i", "u"]
const VOWELS_GLUB = ["a", "i", "o", "u", "oo", "ee"]
const VOWELS_GONZO = ["a", "o", "u", "i", "o", "u"]

const DOUBLED_STOPS = ["bb", "dd", "ff", "gg", "pp", "zz", "mm", "nn"]
const NASAL_CLUSTERS = ["nk", "mp", "ng", "nt", "mb", "nd"]
const SOFT_CODAS = ["b", "g", "p", "m", "k", "nk", "mp", "zz", "p", "b", "g"]
const O_MIDDLES = ["nz", "mb", "ng", "zz", "nk", "mp", "gg", "bb", "pp", "nd", "ck"]
const LE_MIDDLES = ["bb", "dd", "gg", "pp", "zz", "mb", "nk", "mp", "nd", "ff"]

const RESERVED_DEFAULTS = ["grubby", "slinky", "glub", "gonzo"]

const BLOCKLIST = [
	"ass", "fuk", "fuc", "fck", "fag", "feg", "figg", "fap", "fug", "fup",
	"shi", "sha", "shyt", "dik", "dic", "cok", "coc", "cum", "tit", "nig",
	"neg", "slur", "slut", "whor", "piss", "crap", "damn", "hell", "porn",
	"sex", "butt", "poop", "kike", "spic", "chink", "twat", "cunt", "bast",
	"jerk", "suck", "jizz", "bong", "bozo", "pimp", "drunk", "twink", "skank",
	"prick", "spunk", "smut", "shag", "tramp", "meth", "crack", "dope", "weed",
	"snort", "klan", "nazi", "rape", "kill", "dead", "die", "dumb", "dork",
	"fat", "ugly", "snot", "barf", "puke", "fart", "turd", "pee", "boob",
	"oob", "bra", "nip", "dong", "wang", "knob", "cock", "kock", "bitch",
	"hoar", "hoe", "nud", "cring", "spaz", "skid", "slag", "slob", "scum",
	"puss", "puzz", "wank", "tard", "spank", "horny", "kink", "gook", "coon",
	"dago", "dyke", "sicko", "piddl", "swot", "fopp", "diddl", "grop", "stab",
	"slit", "skig", "unt", "skag", "chank", "flabb"
]

const MUNDANE_WORDS = [
	"blog", "slab", "clap", "slap", "snap", "trap", "trip", "flip", "slip",
	"drop", "stop", "shop", "crop", "prop", "crab", "grab", "scab", "drag",
	"flag", "brag", "snag", "slug", "plug", "drug", "smug", "chat", "flat",
	"spat", "brat", "frog", "clog", "smog", "grog", "flog", "drum", "plum",
	"slum", "chum", "spit", "grit", "flit", "grid", "sled", "fled", "bred",
	"spin", "grin", "skin", "thin", "twin", "chin", "shin", "plan", "scan",
	"span", "clan", "bran", "club", "stub", "grub", "chub", "snub", "drip",
	"grip", "clip", "skip", "chip", "ship", "whip", "snip", "flop", "plop",
	"slop", "chop", "glam", "clam", "slam", "spam", "tram", "cram", "pram",
	"gram", "swim", "trim", "brim", "grim", "slim", "skim", "prim", "step",
	"prep", "spot", "slot", "plot", "blot", "clot", "trot", "knot", "shot",
	"shut", "chatty", "bratty", "catty", "fatty", "nasty", "grumpy", "cranky",
	"stinky", "chunky", "clunky", "funky", "skunk", "trunk", "blank", "frank",
	"plank", "prank", "shank", "flank", "crank", "drank", "stank", "thank",
	"drink", "blink", "brink", "clink", "plink", "stink", "think", "block",
	"clock", "flock", "frock", "knock", "shock", "smock", "stock", "brick",
	"chick", "click", "flick", "slick", "stick", "thick", "trick", "black",
	"clack", "flack", "knack", "shack", "slack", "smack", "snack", "stack",
	"track", "whack", "wreck", "check", "fleck", "speck", "pluck", "cluck",
	"chuck", "shuck", "stuck", "truck", "gloom", "bloom", "broom", "groom",
	"room", "boom", "zoom", "doom", "loom", "spoon", "swoon", "croon", "scoop",
	"stoop", "troop", "droop", "sloop", "snoop", "swoop", "creep", "sheep",
	"sleep", "steep", "sweep", "bleep", "cheep", "green", "queen", "sheen",
	"muggy", "flinty"
]

static func _pick(arr: Array, rng: RandomNumberGenerator) -> String:
	return String(arr[rng.randi() % arr.size()])

static func _is_valid_candidate(name: String, onset: String, style: int, taken: Dictionary) -> bool:
	var low = name.to_lower()
	if low.length() < 4 or low.length() > 7:
		return false
	if taken.has(low):
		return false
	if low in MUNDANE_WORDS:
		return false
	for bad in BLOCKLIST:
		if low.find(bad) != -1:
			return false
	# Reject triple identical letters
	for i in range(low.length() - 2):
		if low[i] == low[i + 1] and low[i] == low[i + 2]:
			return false
	# Avoid double-L tongue twisters on -le names
	if style == 4 and onset.to_lower().find("l") != -1:
		return false
	if low.find("ii") != -1 or low.find("uu") != -1 or low.find("aa") != -1:
		return false
	# Avoid identical first & middle consonant echo around a single vowel (e.g. Bobbo)
	if low.length() >= 4 and low[0] == low[2] and (low[1] == "a" or low[1] == "e" or low[1] == "i" or low[1] == "o" or low[1] == "u"):
		return false
	return true

static func generate_unique_name(seed_val: int, existing_names: Array = [], salt: int = 0) -> String:
	var taken = {}
	for d in RESERVED_DEFAULTS:
		taken[d] = true
	for n in existing_names:
		var clean = String(n).strip_edges().to_lower()
		if clean != "":
			taken[clean] = true

	var all_onsets = []
	for o in SINGLE_ONSETS:
		all_onsets.append(o)
	for o in SOFT_BLENDS:
		all_onsets.append(o)

	var rng = RandomNumberGenerator.new()
	rng.seed = int(abs(seed_val)) + salt * 7919 + 17

	for _attempt in range(250):
		var style = rng.randi() % 5
		var onset = ""
		var cand = ""
		if style == 0:
			# Grubby vibe
			onset = _pick(all_onsets, rng)
			cand = onset + _pick(VOWELS_GRUBBY, rng) + _pick(DOUBLED_STOPS, rng) + "y"
		elif style == 1:
			# Slinky vibe
			onset = _pick(all_onsets, rng)
			cand = onset + _pick(VOWELS_SLINKY, rng) + _pick(NASAL_CLUSTERS, rng) + "y"
		elif style == 2:
			# Glub vibe (1-syllable)
			onset = _pick(SOFT_BLENDS, rng)
			var v = _pick(VOWELS_GLUB, rng)
			var coda = _pick(SOFT_CODAS, rng)
			if v.length() == 2:
				coda = _pick(["p", "b", "m", "k"], rng)
			cand = onset + v + coda
		elif style == 3:
			# Gonzo vibe
			onset = _pick(all_onsets, rng)
			cand = onset + _pick(VOWELS_GONZO, rng) + _pick(O_MIDDLES, rng) + "o"
		else:
			# Wobble vibe
			onset = _pick(all_onsets, rng)
			cand = onset + _pick(VOWELS_GRUBBY, rng) + _pick(LE_MIDDLES, rng) + "le"

		if _is_valid_candidate(cand, onset, style, taken):
			return cand

	# Guaranteed unique fallback
	var fallback_bases = ["Bloop", "Mop", "Zib", "Pip", "Glim", "Wob", "Plip", "Nib"]
	var suffix_idx = 2
	while true:
		for base in fallback_bases:
			var f_cand = base + str(suffix_idx)
			if not taken.has(f_cand.to_lower()):
				return f_cand
		suffix_idx += 1
	return "Bloop2"
