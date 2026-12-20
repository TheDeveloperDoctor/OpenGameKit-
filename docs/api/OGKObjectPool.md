# OGKObjectPool

*extends RefCounted* · source: [`addons/opengamekit/core/object_pool.gd`](../../addons/opengamekit/core/object_pool.gd)

Reuses nodes instead of instancing/freeing them during gameplay.

Instancing scenes and freeing nodes mid-run causes frame hitches on low-end
phones. A pool pre-creates nodes once and toggles them on/off.
Pooled nodes may implement ``on_pool_acquire() and
``on_pool_release() to reset their own state.
```gdscript
var pool := OGKObjectPool.new(func() -> Node: return SPARK.instantiate(), self, 8)
var spark := pool.acquire() as Node2D
pool.release(spark)
```

## Methods

### `func acquire() -> Node`

Returns an active node, reusing a released one when available.

### `func release(node: Node) -> void`

Returns `node` to the pool. Nodes beyond `max_size` are freed.

### `func release_all() -> void`

Releases every active node.

### `func active_count() -> int`

Active (acquired) node count.

### `func free_count() -> int`

Idle (released) node count.

### `func active_nodes() -> Array[Node]`

Snapshot of active nodes, safe to iterate while releasing.
