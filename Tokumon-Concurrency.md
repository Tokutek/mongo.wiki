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
MongoDB single node write performance does not scale with the number of cores.
A reader write lock protects each database's meta-data.
Since write operations get a write lock on this lock, and hold this lock until the write operation is complete, writes are serialized.

MongoDB single node read performance does scale with the number of cores.
Since queries get a read lock on the reader write lock, reads are concurrent.

Tokumon must change the meta-data locking scheme to allow concurrent reads and writes.

# Locking in MongoDB

# Locking in Tokumon

# Design Alternatives
