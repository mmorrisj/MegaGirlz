extends SceneTree
## Headless test runner. From the project folder:
##   godot --headless --path . -s res://tests/run_tests.gd
##
## To run them several times faster, in parallel: python tools/run_tests.py
##
## Runs every test_* method in every tests/test_*.gd file. Each test gets a
## TestContext and should await its helpers. Exit code 0 means all passed.
##
## A test fails if a check fails or if Godot reports any error while it runs
## (a script error, push_error(), or an engine error). A script error ends
## the test function early, so without this it would look like a pass.
##
## "-- --part=2/8" runs only every eighth test, starting with the second.

const TestContextScript: GDScript = preload("res://tests/support/test_context.gd")
const TEST_DIR: String = "res://tests/"


func _initialize() -> void:
	_run_all.call_deferred()


func _run_all() -> void:
	var ctx: TestContext = TestContextScript.new(self)
	var errors := ErrorCounter.new()
	OS.add_logger(errors)
	var part: Vector2i = _get_part()
	if part.y == 0:
		quit(1)
		return
	var listed_count: int = 0
	var test_count: int = 0
	var failed_tests: int = 0
	for listed: String in DirAccess.get_files_at(TEST_DIR):
		# In an exported pack scripts are listed as "<name>.gd.remap".
		var file_name: String = listed.trim_suffix(".remap")
		if not (file_name.begins_with("test_") and file_name.ends_with(".gd")):
			continue
		var script: GDScript = load(TEST_DIR + file_name)
		if script == null or not script.can_instantiate():
			# Every part reports it: its tests can't be counted.
			listed_count += 1
			test_count += 1
			failed_tests += 1
			print("FAIL %s (the file does not load; see the errors above)" % file_name)
			continue
		var suite: Object = script.new()
		for method: Dictionary in script.get_script_method_list():
			var method_name: String = method.name
			if not method_name.begins_with("test_"):
				continue
			listed_count += 1
			if listed_count % part.y != part.x % part.y:
				continue
			var test_name: String = "%s.%s" % [file_name.get_basename(), method_name]
			var failures_before: int = ctx.failures
			ctx.current_test = test_name
			errors.take()  # Drop anything logged between tests.
			await Callable(suite, method_name).call(ctx)
			await ctx.reset()
			test_count += 1
			var test_errors: Array[String] = errors.take()
			var passed: bool = ctx.failures == failures_before and test_errors.is_empty()
			if not passed:
				failed_tests += 1
			print("%s %s" % ["ok  " if passed else "FAIL", test_name])
			for error in test_errors:
				print("     error: %s" % error)
	OS.remove_logger(errors)
	if part.y > 1:
		print("\npart %d/%d of %d tests" % [part.x, part.y, listed_count])
	print("\n%d tests, %d failed (%d checks, %d failed)" % [
		test_count, failed_tests, ctx.checks, ctx.failures])
	quit(1 if failed_tests > 0 else 0)


## Which part to run and how many there are, from "--part=2/8". (1, 1) is
## everything; (0, 0) is a part that makes no sense.
func _get_part() -> Vector2i:
	for argument in OS.get_cmdline_user_args():
		if not argument.begins_with("--part="):
			continue
		var numbers: PackedStringArray = argument.trim_prefix("--part=").split("/")
		if numbers.size() == 2 and numbers[0].is_valid_int() and numbers[1].is_valid_int():
			var part := Vector2i(int(numbers[0]), int(numbers[1]))
			if part.x >= 1 and part.x <= part.y:
				return part
		printerr("Bad argument: %s (expected something like --part=2/8)" % argument)
		return Vector2i.ZERO
	return Vector2i.ONE
