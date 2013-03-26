# TokuMon Concurrency (you're right, this is weird)

# The Project

* Write wiki documenting this design.
* Add rwlock at the collection level.
* Redo write operations to use read locks rather than write locks.
* Retry write operations with a write lock when it needs to create a collection.
* Create concurrent query benchmark.  Add uncompressible data. Run out of memory.
* Create concurrent update benchmark.  Add invariant for correctness testing.
  * http://github.com/leifwalsh/cortisol
* Get profile data when running these benchmarks.

# The Performance Scaling Problem

* A reader write lock protects each database's meta-data. 
* MongoDB single node read performance scales with the number of cores.  Since queries get a read lock on the databases meta-data lock, reads are concurrent.
* MongoDB single node write performance does not scale with the number of cores.  Since write operations get a write lock on the databases meta-data lock, and hold this lock until the write operation is complete, writes are serialized.
* Tokumon will change the meta-data locking scheme to allow concurrent reads and writes.

# Locking in MongoDB

## Reader Writer Locks per Database

* Each MongoDB database has a reader writer lock.
* There is an in memory map that allows one to find the reader write lock for a database given the database name.
* Queries on a collection in a database find the reader writer lock in the map given the database name, and acquire a read lock on the lock.
* The lock is held until the query operation completes.
* Writes to a collection in a database also find the reader writer lock in the map given the database name, and acquire a write lock on the lock.
* The lock is held until the write operation completes.

## The QLock

* The qlock is a global lock that supports four locking levels.
  * 'r' allows concurrent 'r', 'w', and 'R' locks; blocked by 'W' locks
  * 'w' allows concurrent 'r' and 'w' locks; blocked by 'R' and 'W' locks
  * 'R' allows concurrent 'r' and 'R' locks; blocked by 'w' and 'W' locks
  * 'W' locks are exclusive, blocked by 'r', 'w', and 'R' locks
* Queries on a collection acquire a read lock on the database's reader writer lock as described above.
* In addition, an 'r' lock is acquired on the qlock.
* Writes on a collection acquire a write lock on the database's reader write lock as described above.
* In addition, a 'w' lock is acquired on the qlock.
* Some operations in MongoDB need to lock out all other database operations.  They acquire an 'R' or 'W' lock on the qlock for these operations.

## Index Creation

## Questions

* What happens, if anything, when a cache miss occurs WRT locking?
  - A `PageFaultException` (I think that's the name) is thrown, and it's caught and retried by a loop like this higher up where the lock is taken:
    ```c++
    while (true) {
        try {
            Lock::DBRead lk(ns);
            doSomething();
            break;
        } catch (PageFaultException &e) {
            continue;
        }
    }
    ```

# Locking in Tokumon with database locks

* The Tokutek fractal tree can handle concurrent reads and writes.
* Locking in Tokumon will delegate row level locking to the fractal tree.
* Tokumon will use the database's reader writer lock to allow concurrent access to the meta-data.
* Since write operations typically do not change the meta-data, write operations will acquire read locks on the database's reader write lock, instead of write locks as in MongoDB.

## Implicit collection creation

* Creating a collection requires a write lock on the meta-data since the meta-data is being changed.
* When a write operation needs to implicitly create a collection, the read lock acquired for the write operation will be released, a write lock will be taken, and the write operation will be restarted.

## Multi-key

* If you insert a document that has an array as the value of an indexed field, this causes that index to become "multi-key".  If an index is multi-key, queries will need to do de-duplication when reading from that index.
* Currently, the metadata about whether an index is multi-key is stored in the (per-collection) `NamespaceDetails` object, which is stored on disk in the namespace index.
* So when an index becomes multi-key, the same transaction must modify the namespace index, and this would require a write lock on the database, or at least on the collection.
* We need to do some investigation to determine how to handle this.

## Index Creation

## Drawbacks of database level locking
These operations block out reads and write on the other collections in the same database.
* Creating a collection takes the database's write lock.
* Dropping a collection takes the database's write lock.
* Creating an index takes the database's write lock.
* Dropping an index takes the database's write lock.

# Locking in Tokumon with database and collection locks

# Design Alternatives
* The fractal tree's lock tree could be used to transactionally manage meta-data locks.
* These locks could be acquired and released as side effects of reading and writing rows in the namespace dictionary.
* Alternately, these locks could be managed by the lock tree if APIs similar to BDB's lock APIs were supported.  
* The current lock tree does not support read locks, which are necessary to support the meta-data locking.

# Benchmarks

We ran in-memory tests and out-of-memory tests on vanilla mongodb 2.4.0 and tokumon at 31531af, using cortisol at 52ab434, on roadrunner (8 cores, 8GB RAM, 3x1TB RAID0 array).  Each test was 60 seconds, and each concurrency level was run twice.

At this revision of tokumon, we have a bug where every index is clustering.  This caused the load phase to be slower, and for updates and saves to be slower.

## In-memory

The in-memory tests used the following configuration:
```
--collections 1
--indexes 0
--documents 1000000
--fields 2
--padding 100
--compressibility 0.50
```

In vanilla, the load speed was 22792.422844 inserts/s and the size was 1.2G.
In tokumon, the load speed was 15092.933327 inserts/s and the size was 238M.

[[images/tokumon-concurrency-inmem-pq.png]]

[[images/tokumon-concurrency-inmem-upd.png]]

[[images/tokumon-concurrency-inmem-sav.png]]

## Out-of-memory

The out-of-memory tests used the following configuration:
```
--collections 1
--indexes 3
--documents 25000000
--fields 2
--padding 400
--compressibility 0.50
```

In vanilla, the load speed was 11552.757499 inserts/s and the size was 21G.
In tokumon, the load speed was 1110.261560 inserts/s and the size was 29G.

Don't worry about the bad load performance, that's partly due to the clustering bug mentioned above, and partly due to the fact that we have some bad memory behavior and we started swapping badly midway through the load, which completely tanked performance.  The following graphs should be mostly ok though.

[[images/tokumon-concurrency-outmem-pq.png]]

[[images/tokumon-concurrency-outmem-upd.png]]

[[images/tokumon-concurrency-outmem-sav.png]]