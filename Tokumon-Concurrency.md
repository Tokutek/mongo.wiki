# The Project (why do i need to do this here to get the wiki to render correctly?)
# The Project
* Write wiki documenting this design.
* Add rwlock at the collection level.
* Redo write operations to use read locks rather than write locks.
* Retry write operations with a write lock when it needs to create a collection.
* Created concurrent query benchmark.  Add uncompressible data. Run out of memory.
* Created concurrent update benchmark.  Add invariant for correctness testing.
  * http://github.com/leifwalsh/cortisol
* Get profile data when running these benchmarks.

# The Performance Scaling Problem
* MongoDB single node write performance does not scale with the number of cores.  A reader write lock protects each database's meta-data.  Since write operations get a write lock on this lock, and hold this lock until the write operation is complete, writes are serialized.
* MongoDB single node read performance does scale with the number of cores.  Since queries get a read lock on the reader write lock, reads are concurrent.
* Tokumon must change the meta-data locking scheme to allow concurrent reads and writes.

# Locking in MongoDB
* Each MongoDB database has a reader writer lock.
* There is an in memory map that allows one to find the reader write lock for a database given the database name.
* Queries on a database find the reader writer lock in the map given the database name, and acquire a read lock on the lock.
* The lock is held until the query operation completes.
* Writes to a database also find the reader writer lock in the map given the database name, and acquire a write lock on the lock.
* The lock is held until the write operation completes.

## Questions
* What happens when a cache miss occurs WRT locking?
* What about the global qlock?

# Locking in Tokumon
* The Tokutek fractal tree can handle concurrent reads and writes.
* Locking in Tokumon will delegate row level locking to the fractal tree.
* However, the in memory meta-data objects for each database and collection must be protected from concurrent reads and writes.

## Questions
* How to handle implicit collection creation?
* What about multi-key?
* What about concurrency within a database?

# Design Alternatives
