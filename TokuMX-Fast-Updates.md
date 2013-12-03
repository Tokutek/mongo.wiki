# Introduction
TokuMX is built on TokuKV, the fractal tree indexing library from Tokutek. One of the unique features of TokuKV is the ability to send an "update" message to a key-value pair, which modifies the "value" without looking up the "key". TokuMX utilizes the update message feature to implement "fastupdates", a seamless optimization to the common update() path that has very positive performance implications but affects certain update and upsert semantics. The benefits and "gotchas" are described below.

## Why are fast updates fast?
By sending an update message directly to the affected row without performing a query, we avoid:
1.) The CPU cycles involved in retrieving the row from the fractal tree. This means higher in-memory throughput. In common cases, this is worth a factor of 2 in throughput.
2.) The I/O required to fetch the row from storage, if it's not in memory. This means _much_ I/O when operating on a large collection, as well as a smaller working set. Because fast updates may be performed without an I/O lookup compared to regular updates which do, the speedup can be orders of magnitude.

## When can an update operation be made "fast"?
Any update operation that will _not_ affect secondary indexes (note: a clustering secondary index is _always_ affected by any update operation) can be made fast, transparently to the user.

## Fast updates sometimes have different update and upsert semantics. What does that mean?
Fast updates do not read the rows they modify. Therefore, any decision that is usually made on the spot (such as if an update is valid, or if an upsert is required) is not made until the message is applied, which may not happen until an unspecified time in the future (we will not describe fractal tree internals in this document). The result is that fast updates always perform upserts if necessary, whether the user requested an upsert or not. Further, if a malformed fast update is sent to a row, the result of that operation iwll not be known until the message is applied, which may not be un til the next client reads the row. Such malformed updates will be _unapplied_ and the row is left _unaffected_. This may not be desirable during development stages where bad updates need to throw errors immediately. It may be acceptable in production when errors are never supposed to happen and may be dealt with asynchronously, where the benefit is performance.


# Impact on replication
## Oplog processing (AKA background sync)
Normal updates are logged as a full before and after image of the document. Fast updates are logged as a primary key and an update object (eg: { $inc: { c: 1 } }). Because secondaries may have different indexes than their primary, secondaries use the same high-level code path to perform the update as the primary, which will detect when an update must go down the regular path because an index is affected. This means a secondary with different indexes than the primary may lag behind, doing the more expensive, traditional update operation.

## Failover + rollback
Normal updates are trivial to roll back in the case of replication failover - if a row A was replaced by row B, the rollback operation simply looks up row B and replaces it with row A. Fast updates may only rollback if they are "invertible", which we define as an update program that has an "agreed-upon" inverse. We will talk more about what "agreed-upon" means later. First, consider the following operations: { $set: { a: 1 } }, { $inc: { z: 5 } }.
 
### For the $set operation, it is not obvious what the inverse would look like. $unset? Not quite - an $unset may unset a value that already existed, which leavmigrationes the rolled-back state different than the state of the document with no update applied.

### For the $inc operation, it is intuitive that inc(X) is inverted by inc(-X). That is, to roll back an increment of 5 we should decrement by 5. This _almost always_ leaves the original object in the same state as if the update was not applied - expect for one case - when the original object did not have the field to be modified in the first place. If we update an object { x: 1 } with { $inc: { y: 1 } } we are left with { x: 1, y : 1 }. If we performed a "fast update" and rolled it back, we would apply the inverted operation { $inc: { y: -1 } and be left with { x: 1, y: 0 }, which is _not_ the same as { x:  1 }. We felt that this difference was trivial enough to be acceptable, so $inc operations have this modified rollback semantic and are therefore eligible for the "fast update" optimization! At the time of this writing, _only_ $inc is considered "invertible" by TokuMX, and therefore is the only optimized operation.

## Impact on sharding
Fast updates may only be applied to documents when the query portion of the update specifies the full primary key. For sharded collections, the primary key is usually the shard key + _id. The only thing special about fast udpates with sharding is that the _implementation_ is responsible for detecting that an update is happening over the shard key and must be logged during a migration. This case is tested under jstests/sharding/fastupdates_during_migration.js