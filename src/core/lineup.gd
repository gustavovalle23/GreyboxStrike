extends RefCounted

const TEAM_SIZE := 5
const MAX_HUMANS := 10
const TEAMS := ["blue", "red"]
const BOT_NAMES := {
	"blue": ["Ana", "Bruno", "Carla", "Davi", "Zeca"],
	"red": ["Elias", "Fábio", "Gil", "Helena", "Íris"],
}


static func human_id(peer: int) -> String:
	return "p%d" % peer


static func team_for(join_index: int) -> String:
	return TEAMS[join_index % 2]


static func build(humans: Array) -> Array:
	var teams := {"blue": [], "red": []}
	for i in mini(humans.size(), MAX_HUMANS):
		var h: Dictionary = humans[i]
		var team := team_for(i)
		teams[team].append({"id": human_id(h.peer), "team": team, "label": h.name, "peer": h.peer})
	var out := []
	for team in TEAMS:
		out.append_array(teams[team])
	for team in TEAMS:
		var names: Array = BOT_NAMES[team]
		for i in TEAM_SIZE - teams[team].size():
			out.append({"id": names[i].to_lower(), "team": team, "label": names[i], "peer": 0})
	return out
