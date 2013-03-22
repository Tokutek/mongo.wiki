* Write wiki documenting this design.
* Add rwlock at the collection level.
* Redo write operations to use read locks rather than write locks.
* Retry write operations with a write lock when it needs to create a collection.
* Created concurrent query benchmark.  Add uncompressible data. Run out of memory.
* Created concurrent update benchmark.  Add invariant for correctness testing.
  * http://github.com/leifwalsh/cortisol
* Get profile data when running these benchmarks.