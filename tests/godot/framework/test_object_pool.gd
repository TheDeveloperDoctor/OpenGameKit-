extends OGKTestCase


class Pooled:
	extends Node2D
	var acquired: int = 0
	var released: int = 0

	func on_pool_acquire() -> void:
		acquired += 1

	func on_pool_release() -> void:
		released += 1


func _pool(prewarm: int = 0, max_size: int = 4) -> OGKObjectPool:
	return OGKObjectPool.new(func() -> Node: return Pooled.new(), self, prewarm, max_size)


func test_prewarm_creates_hidden_free_nodes() -> void:
	var pool := _pool(3)
	assert_eq(pool.free_count(), 3)
	assert_eq(pool.active_count(), 0)
	pool.release_all()


func test_acquire_reuses_released_node() -> void:
	var pool := _pool()
	var first := pool.acquire() as Pooled
	pool.release(first)
	var second := pool.acquire() as Pooled
	assert_eq(second, first)
	assert_eq(second.acquired, 2)
	assert_eq(second.released, 1)
	assert_true(second.visible)
	pool.release_all()


func test_released_node_is_hidden_and_disabled() -> void:
	var pool := _pool()
	var node := pool.acquire() as Pooled
	pool.release(node)
	assert_false(node.visible)
	assert_eq(node.process_mode, Node.PROCESS_MODE_DISABLED)


func test_release_of_foreign_node_is_ignored() -> void:
	var pool := _pool()
	var stranger := Pooled.new()
	pool.release(stranger)
	assert_eq(pool.free_count(), 0)
	stranger.free()


func test_pool_beyond_max_size_frees_nodes() -> void:
	var pool := _pool(0, 1)
	var a := pool.acquire()
	var b := pool.acquire()
	pool.release(a)
	pool.release(b)
	assert_eq(pool.free_count(), 1)
	assert_true(b.is_queued_for_deletion())


func test_release_all_returns_everything() -> void:
	var pool := _pool()
	for i in 3:
		pool.acquire()
	pool.release_all()
	assert_eq(pool.active_count(), 0)
	assert_eq(pool.free_count(), 3)
