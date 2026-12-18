extends RefCounted

const TEAMS := ["blue", "red"]

var round_time := 115.0
var freeze_time := 5.0
var buy_time := 15.0
var post_round_time := 4.0
var match_over_time := 7.0
var rounds_to_win := 5

var score := {"blue": 0, "red": 0}
var round_number := 0
var phase := "idle"
var phase_timer := 0.0
var time_left := 0.0
var winner := ""
var alive := {}


func start_round(roster: Dictionary) -> void:
	alive = roster.duplicate()
	round_number += 1
	phase = "freeze"
	phase_timer = freeze_time
	time_left = round_time
	winner = ""


func reset_match() -> void:
	score = {"blue": 0, "red": 0}
	round_number = 0
	phase = "idle"


func tick(dt: float) -> String:
	match phase:
		"freeze":
			phase_timer -= dt
			if phase_timer <= 0.0:
				phase = "live"
				return "live"
		"live":
			time_left = maxf(0.0, time_left - dt)
			if time_left <= 0.0:
				var blue := count("blue")
				var red := count("red")
				return _end("blue" if blue > red else ("red" if red > blue else ""))
		"over":
			phase_timer -= dt
			if phase_timer <= 0.0:
				if match_winner() != "":
					phase = "match_over"
					phase_timer = match_over_time
					return "match_over"
				return "next"
		"match_over":
			phase_timer -= dt
			if phase_timer <= 0.0:
				return "restart"
	return ""


func kill(id: String) -> String:
	if not alive.has(id):
		return ""
	alive.erase(id)
	if phase != "live":
		return ""
	var blue := count("blue")
	var red := count("red")
	if blue == 0 and red == 0:
		return _end("")
	if blue == 0:
		return _end("red")
	if red == 0:
		return _end("blue")
	return ""


func count(team: String) -> int:
	var n := 0
	for id in alive:
		if alive[id] == team:
			n += 1
	return n


func can_buy() -> bool:
	return phase == "freeze" or (phase == "live" and round_time - time_left <= buy_time)


func buy_time_left() -> float:
	if phase == "freeze":
		return phase_timer + buy_time
	if phase == "live":
		return maxf(0.0, buy_time - (round_time - time_left))
	return 0.0


func can_move() -> bool:
	return phase == "live" or phase == "over"


func match_winner() -> String:
	for team in TEAMS:
		if score[team] >= rounds_to_win:
			return team
	return ""


func _end(team: String) -> String:
	winner = team
	if team != "":
		score[team] += 1
	phase = "over"
	phase_timer = post_round_time
	return "round_over"
