class_name OGKObjectPool
extends RefCounted
## Reuses nodes instead of instancing/freeing them during gameplay.
##
## Instancing scenes and freeing nodes mid-run causes frame hitches on low-end
## phones. A pool pre-creates nodes once and toggles them on/off.
## Pooled nodes may implement [code]on_pool_acquire()[/code] and
## [code]on_pool_release()[/code] to reset their own state.
## [codeblock]
## var pool := OGKObjectPool.new(func() -> Node: return SPARK.instantiate(), self, 8)
## var spark := pool.acquire() as Node2D
## pool.release(spark)
## [/codeblock]

const ACQUIRE_HOOK := &"on_pool_acquire"
const RELEASE_HOOK := &"on_pool_release"

var max_size: int

var _factory: Callable
var _parent: Node
var _free: Array[Node] = []
var _active: Dictionary = {}


## [param factory] must return a new [Node]. Nodes are parented to [param parent].
func _init(factory: Callable, parent: Node, prewarm: int = 0, max_pool_size: int = 256) -> void:
	assert(factory.is_valid(), "OGKObjectPool needs a valid factory")
	_factory = factory
	_parent = parent
	max_size = max_pool_size
	for i in prewarm:
		_free.append(_deactivate(_create()))


## Returns an active node, reusing a released one when available.
func acquire() -> Node:
	var node: Node = _free.pop_back() if not _free.is_empty() else _create()
	_active[node.get_instance_id()] = node
	node.process_mode = Node.PROCESS_MODE_INHERIT
	if node is CanvasItem:
		(node as CanvasItem).visible = true
	if node.has_method(ACQUIRE_HOOK):
		node.call(ACQUIRE_HOOK)
	return node


## Returns [param node] to the pool. Nodes beyond [member max_size] are freed.
func release(node: Node) -> void:
	var id := node.get_instance_id()
	if not _active.has(id):
		return
	_active.erase(id)
	if node.has_method(RELEASE_HOOK):
		node.call(RELEASE_HOOK)
	if _free.size() >= max_size:
		node.queue_free()
		return
	_free.append(_deactivate(node))


## Releases every active node.
func release_all() -> void:
	for node: Node in _active.values():
		release(node)


## Active (acquired) node count.
func active_count() -> int:
	return _active.size()


## Idle (released) node count.
func free_count() -> int:
	return _free.size()


## Snapshot of active nodes, safe to iterate while releasing.
func active_nodes() -> Array[Node]:
	var nodes: Array[Node] = []
	nodes.assign(_active.values())
	return nodes


func _create() -> Node:
	var node: Node = _factory.call()
	assert(node != null, "OGKObjectPool factory returned null")
	if _parent != null:
		_parent.add_child(node)
	return node


func _deactivate(node: Node) -> Node:
	node.process_mode = Node.PROCESS_MODE_DISABLED
	if node is CanvasItem:
		(node as CanvasItem).visible = false
	return node
