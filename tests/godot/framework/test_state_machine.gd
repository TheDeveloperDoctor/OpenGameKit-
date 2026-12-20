extends OGKTestCase

var _log: Array[String] = []


func before_each() -> void:
	_log.clear()


func _machine() -> OGKStateMachine:
	var fsm := OGKStateMachine.new()
	fsm.add_state(
		&"idle", func() -> void: _log.append("enter idle"), Callable(), func() -> void: _log.append("exit idle")
	)
	fsm.add_state(
		&"run", func() -> void: _log.append("enter run"), func(d: float) -> void: _log.append("tick %.1f" % d)
	)
	return fsm


func test_start_enters_state() -> void:
	var fsm := _machine()
	fsm.start(&"idle")
	assert_true(fsm.is_in(&"idle"))
	assert_eq(_log, ["enter idle"] as Array[String])


func test_transition_runs_exit_then_enter_and_signals() -> void:
	var fsm := _machine()
	var changes := watch(fsm.state_changed)
	fsm.start(&"idle")
	assert_true(fsm.transition_to(&"run"))
	assert_eq(_log, ["enter idle", "exit idle", "enter run"] as Array[String])
	assert_eq(changes.size(), 1)
	assert_eq(fsm.previous, &"idle")


func test_declared_transitions_block_illegal_moves() -> void:
	var fsm := _machine()
	fsm.allow(&"idle", &"run")
	fsm.start(&"run")
	assert_false(fsm.transition_to(&"idle"))
	assert_true(fsm.is_in(&"run"))


func test_unknown_state_is_rejected() -> void:
	var fsm := _machine()
	fsm.start(&"idle")
	assert_false(fsm.can_transition_to(&"missing"))


func test_update_ticks_active_state_and_tracks_time() -> void:
	var fsm := _machine()
	fsm.start(&"run")
	fsm.update(0.5)
	fsm.update(0.25)
	assert_has(_log, "tick 0.5")
	assert_near(fsm.time_in_state, 0.75)
