extends OGKTestCase


func test_damage_reduces_health_and_kills_at_zero() -> void:
	var health := OGKHealth.new(2)
	var deaths := watch(health.died)
	health.damage(1)
	assert_eq(health.current, 1)
	assert_eq(deaths.size(), 0)
	health.damage(5)
	assert_eq(health.current, 0)
	assert_true(health.is_dead())
	assert_eq(deaths.size(), 1)


func test_shield_absorbs_damage_first() -> void:
	var health := OGKHealth.new(1, 2)
	assert_true(health.add_shield(2))
	var hits := watch(health.damaged)
	health.damage(1)
	assert_eq(health.shield, 1)
	assert_eq(health.current, 1)
	assert_eq(hits[0], [1, 1, true])


func test_shield_caps_at_capacity() -> void:
	var health := OGKHealth.new(1, 1)
	assert_true(health.add_shield(1))
	assert_false(health.add_shield(1))
	assert_eq(health.shield, 1)


func test_heal_caps_at_max_and_ignores_dead() -> void:
	var health := OGKHealth.new(3)
	health.damage(2)
	health.heal(10)
	assert_eq(health.current, 3)
	health.damage(3)
	health.heal(1)
	assert_eq(health.current, 0)


func test_no_damage_after_death() -> void:
	var health := OGKHealth.new(1)
	var deaths := watch(health.died)
	health.damage(1)
	health.damage(1)
	assert_eq(deaths.size(), 1)


func test_reset_restores_full_health() -> void:
	var health := OGKHealth.new(2)
	health.add_shield()
	health.damage(3)
	health.reset()
	assert_eq(health.current, 2)
	assert_eq(health.shield, 0)
