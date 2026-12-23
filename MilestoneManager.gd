extends Node

signal milestone_unlocked(milestone_id, title, desc)

const SAVE_PATH = "user://milestones.json"

const MILESTONE_ORDER = [
	"first_egg", "dance_party", "treasure_hunter", "bubble_popper",
	"high_flier", "group_nap", "squeaky_clean", "peek_a_boo"
]

const MILESTONES = {
	"first_egg": {"title": "Egg Hatcher", "desc": "Hatch a new OrbPal", "goal": 1, "icon": "egg"},
	"dance_party": {"title": "Dance Party", "desc": "2+ pals dance together", "goal": 1, "icon": "music"},
	"treasure_hunter": {"title": "Treasure Hunter", "desc": "Dig up 5 treasures", "goal": 5, "icon": "gem"},
	"bubble_popper": {"title": "Bubble Popper", "desc": "Pop 10 soap bubbles", "goal": 10, "icon": "bubble"},
	"high_flier": {"title": "Sky Bouncer", "desc": "Bounce 5x on trampoline", "goal": 5, "icon": "star"},
	"group_nap": {"title": "Cozy Nap", "desc": "2+ pals nap on a bed", "goal": 1, "icon": "moon"},
	"squeaky_clean": {"title": "Squeaky Clean", "desc": "Bathe a muddy OrbPal", "goal": 1, "icon": "drop"},
	"peek_a_boo": {"title": "Peek-a-Boo", "desc": "Find a hiding OrbPal", "goal": 1, "icon": "eye"}
}

var progress: Dictionary = {}
var unlocked: Dictionary = {}
var autosave_enabled: bool = true

func _ready():
	load_milestones()

func load_milestones():
	progress.clear()
	unlocked.clear()
	var f = File.new()
	if f.file_exists(SAVE_PATH):
		if f.open(SAVE_PATH, File.READ) == OK:
			var res = JSON.parse(f.get_as_text())
			f.close()
			if res.error == OK and res.result is Dictionary:
				var p_dict = res.result.get("progress", {})
				var u_dict = res.result.get("unlocked", {})
				if p_dict is Dictionary:
					progress = p_dict
				if u_dict is Dictionary:
					unlocked = u_dict

func save_milestones():
	if not autosave_enabled:
		return
	var f = File.new()
	if f.open(SAVE_PATH, File.WRITE) == OK:
		f.store_string(JSON.print({"progress": progress, "unlocked": unlocked}, "  "))
		f.close()

func record_progress(id: String, amount: int = 1):
	if not MILESTONES.has(id):
		return
	var info = MILESTONES[id]
	var goal = int(info["goal"])
	var prev = int(progress.get(id, 0))
	var next = min(goal, prev + amount)
	if next == prev and bool(unlocked.get(id, false)):
		return
	progress[id] = next
	if next >= goal and not bool(unlocked.get(id, false)):
		unlocked[id] = true
		save_milestones()
		if AudioManager:
			AudioManager.play_material_pickup()
		emit_signal("milestone_unlocked", id, String(info["title"]), String(info["desc"]))
	elif next != prev:
		save_milestones()

func is_unlocked(id: String) -> bool:
	return bool(unlocked.get(id, false))

func get_progress(id: String) -> int:
	return int(progress.get(id, 0))

func get_unlocked_count() -> int:
	var count = 0
	for id in MILESTONE_ORDER:
		if is_unlocked(id):
			count += 1
	return count

func get_total_count() -> int:
	return MILESTONE_ORDER.size()
