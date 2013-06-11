# Invisible

# Replication 

## Summary
   * The oplog is a collection that contains the actions performed by committed transactions.
   * Each oplog entry represents the operations performed by a single committed transaction.
   * While a transaction is executing, the operations that it performs are stored with the transaction.
   * Since this list can become arbitrarily large, the list must be spilled from memory to another collection when it becomes too big.
   * The oplog.refs collection is the collection where these lists are spilled.
   * Since mongo imposes a limit on the size of a document, the representation of the transaction operation must allow for arbitrary expansion.

## Actions on the primary
   * Each transaction maintains a list of operations that must be written to the oplog when the transaction commits.
   * The list is maintained in memory as long as it remains small.
   * If the list gets too big, it is spilled to the oplog.refs collection.
   * If the transaction aborts, the list is deleted.
   * If the transaction commits
      * If the list is in memory, then a single oplog entry containing the list of operations is written to the oplog.
      * Otherwise, a reference to the list in the oplog.refs collection is written to the oplog.

## Actions of the secondary producer
   * The producer fetches oplog entries from the primary, and writes them to the applier and to the local oplog.
   * If the oplog entry contains a reference to the oplog.refs collection, then the producer fetches a range from the primaries oplog.refs collection and writes them to the local oplog.refs collection.
   * The write to the oplog.refs and the oplog must be done in the same transaction.

## Actions of the secondary applier
   * The applier executes an oplog entry within a transaction.
   * If the oplog entry contains ops, then the applier executes those operations.
   * If the oplog entry is a reference to the oplog.refs collection, then the applier reads all of the transaction's oplog entries from the oplog.refs collection and executes them.

## Oplog.refs
   * Oplog.refs is a collection that contains the ops for big transactions
   * documents in the oplog.refs collection look like
      * { _id : {OID,seq}, ops: [ array of ops ] }
   * seq number starts at 0
   * Secondary range scan
      * query({"_id.oid":ObjectId("519d39b272ddeef3396a41a9")}) 
      * returns documents in _id sort order that match the given oid

## TxnOplog - per transaction oplog
   * _seq is the next seq number to be assigned to an op
   * each op gets a seq number
   * _spilled represents whether or not the TxnOplog has been/should be spilled to a collection
   * _m is a vector of ops stored in memory
   * _mem_limit is the upper bound on the size of the ops in _m
   * _mem_size is the sum of the size of the ops in _m
   * when appending an op to the txnoplog, if _m.size() > 1 && _mem_size > _mem_limit, then _m is spilled to the collection
   * a child TxnOplog inherits the _seq and _spilled state of its parent
   * when a TxnOplog child commits
      * it updates the _seq and _spilled state of its parent
      * if it should spill _m, it does so
      * otherwise is appends _m to its parent
   * when an TxnOplog root commits
      * if it should spill _m
         * it does so
         * it logs a ref entry in the oplog
      * else
         * it logs an ops entry in the oplog

## Copy primary oplog.refs range to the secondary oplog.refs
   * begin txn
   * for each doc in remote oplog.refs where _id.oid == oid
      * insert doc into local oplog.refs
   * insert ref oplog entry into the oplog
   * commit txn

## Apply secondary oplog.refs range
   * begin txn
   * for each doc in oplog.refs where _id.oid == oid
      * apply all ops in doc.ops
   * commit txn

## --txnMemLimit
   * set the in memory txn oplog limit
   * default 1MB

## Rollback
   * TODO

## Purge
   * TODO

## Test status
The bigtxn replset tests automate the launch of a replication set, runs a test of our design, and verifies
the results.  Beware that the test may say it succeeded, but in reality it may have crashed.  Also, not that
these tests are noisy.
* mongo --nodb jstests/replsets/bigtxn_3x8m.js
  * pass
* mongo --nodb jstests/replsets/bigtxn_nested_2x8m.js
  * pass
* mongo --nodb jstests/replsets/bigtxn_nested_1kxi.js
  * pass
* mongo --nodb jstests/replsets/bigtxn_10kxi.js
  * pass
* mongo --nodb jstests/replsets/bigtxn_nested_10xki.js
  * hits an fassert in the GTIDmanager

The following are manual tests that I am using to test the TxnOplog splitting and packing algorithms.  Run the tests with a mongod primary running with txnMemLimit set to 1000 (or some value of your choice).  Then
examine the oplog.rs and oplog.refs collections to see if the right thing happened.  I did not have time
to automate the verification of the oplog.

* mongo --port XYZ jstests/bigtxn_3x8m.js
* mongo --port XYZ jstests/bigtxn_nested_3x8m.js
* mongo --port XYZ jstests/bigtxn_100xi.js
* mongo --port XYZ jstests/bigtxn_nested_100xi.js 

## Work to do
   * TxnOplog operation packing and spilling
   * Rollback algorithm definition and implementation
   * Purge algorithm definition and implementation
   * Tune producer to applier flow control #105
   * Performance
     * insert oplog.refs flags
     * applier query plan
   * Tests
     * test TxnOplog packing and spilling
       * for root txns
       * for child txns
     * test primary to secondary end to end operations
     * test rollback
     * test purging

# Sharding

TODO