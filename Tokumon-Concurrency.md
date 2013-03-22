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
The scaling problem is caused by a write lock used to protect MongoDB's database and collection meta-data when handling writes.
Since we want Tokumon's write performance to scale with the number of cores, Tokumon must change the meta-data locking scheme to allow concurrent reads and writes.

# Locking in MongoDB

# Locking in Tokumon

# Design Alternatives

