This wiki describes the concurrency seen by MongoDB 2.4 applications.

## Concurrency

### MongoDB allows concurrent queries on any collection in any database
* Query database(a).collection(*) || Query database(a).collection(*)
* Query database(a).collection(*) || Query database(b).collection(*), a != b

### MongoDB does not allow concurrent insertions to the same database
* Insert database(a).collection(*) blocks Insert database(a).collection(*)

### MongoDB does allow concurrent insertions to different databases
* Insert database(a).collection(*) || Insert database(b).collection(*), a != b

### MongoDB queries block insertions to the same database
* Query database(a).collection(*) blocks Insert database(a).collection(*)

### MongoDB insertions block queries in the same database
* Insert database(a).collection(*) blocks Query database(a).collection(*)

### MongoDB allows concurrent insertions and queries in different databases
* Insert database(a).collection(*) || Query database(b).collection(*), a != b
* Query database(a).collection(*) || Insert database(b).collection(*), a != b

### MongoDB does not allow concurrent queries with dropping the collection
* Query database(a).collection(b) blocks database(a).collection(b).drop

### Foreground Index Creation
* ensure index holds a write lock on the database until the index is built
* ensure index blocks queries
  * s.a.ensureIndex() blocks s.a.find()
  * s.a.ensureIndex() blocks s.b.find()
* ensure index blocks insertions
  * s.a.ensureIndex() blocks s.a.insert()
  * s.a.ensureIndex() blocks s.b.insert()
* ensure index blocks another ensure index on the same collection
  * s.a.ensureIndex({a:1}) blocks s.a.ensureIndex({b:1})
* ensure index blocks another ensure index on a different collection in the same database
  * s.a.ensureIndex() blocks s.b.ensureIndex()
* ensure index on different databases run in parallel
  * s.a.ensureIndex() runs in parallel with t.a.ensureIndex()

### Background Index Creation
* background ensure index does not finish until the index is built
* background ensure index periodically yields the processor by sleeping for awhile
* background ensure index + queries run in parallel
* background ensure index + inserts run in parallel
* multiple background ensure index operations on the same collection run in parallel

## Locking

### Reader Writer lock per database
* Each MongoDB database has a reader writer lock.
* There is an in memory map that allows one to find the reader write lock for a database given the database name.
* Queries on a collection in a database find the reader writer lock in the map given the database name, and acquire a read lock on the lock.
* The lock is held until the query operation completes.
* Writes to a collection in a database also find the reader writer lock in the map given the database name, and acquire a write lock on the lock.
* The lock is held until the write operation completes.

### Global qlock
* The qlock is a global lock that supports four locking levels.
  * 'r' allows concurrent 'r', 'w', and 'R' locks; blocked by 'W' locks
  * 'w' allows concurrent 'r' and 'w' locks; blocked by 'R' and 'W' locks
  * 'R' allows concurrent 'r' and 'R' locks; blocked by 'w' and 'W' locks
  * 'W' locks are exclusive, blocked by 'r', 'w', and 'R' locks
* Queries on a collection acquire a read lock on the database's reader writer lock as described above.
* In addition, an 'r' lock is acquired on the qlock.
* Writes on a collection acquire a write lock on the database's reader write lock as described above.
* In addition, a 'w' lock is acquired on the qlock.
* Some operations in MongoDB need to lock out all other database operations. They acquire an 'R' or 'W' lock on the qlock for these operations.

### Background Index Creation Locking 
* The background indexer is run on the client thread.
* A write lock on the database is held while indexing.
* Periodically, the background indexer yields the processor.  It releases the database lock before sleeping for awhile and then reacquires it.
* Concurrency of other operations on the database occur when the indexer is sleeping.
* This algorithm is SLOW.



