class_name ErrorCounter
extends Logger
## Collects every error Godot reports (script errors, push_error(), engine
## errors) so the test runner can fail a test that errored, even when the
## error ended the test function early without a failed check.
##
## Godot may call loggers from any thread, so access is locked.

var _mutex := Mutex.new()
var _errors: Array[String] = []


func _log_error(
	function: String,
	file: String,
	line: int,
	code: String,
	rationale: String,
	_editor_notify: bool,
	error_type: int,
	_script_backtraces: Array[ScriptBacktrace]
) -> void:
	if error_type == ERROR_TYPE_WARNING:
		return
	var message: String = rationale if not rationale.is_empty() else code
	_mutex.lock()
	_errors.append("%s (%s:%d in %s)" % [message, file, line, function])
	_mutex.unlock()


## Returns the errors collected since the last call, and forgets them.
func take() -> Array[String]:
	_mutex.lock()
	var errors: Array[String] = _errors.duplicate()
	_errors.clear()
	_mutex.unlock()
	return errors
