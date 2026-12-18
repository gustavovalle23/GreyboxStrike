extends RefCounted

var failures: Array = []


func check(condition: bool, message: String = "condição falsa") -> void:
	if not condition:
		failures.append(message)


func check_eq(actual, expected, message: String = "") -> void:
	if typeof(actual) != typeof(expected) or actual != expected:
		failures.append("%s esperado %s, veio %s" % [message, str(expected), str(actual)])


func check_near(actual: float, expected: float, tolerance: float = 0.0001, message: String = "") -> void:
	if absf(actual - expected) > tolerance:
		failures.append("%s esperado ~%s, veio %s" % [message, str(expected), str(actual)])
