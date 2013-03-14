THIS WIKI IS NOT COMPLETE 

This document describes the user experience and behavior of replication in TokuMon.

# TokuMon Replication

First, quick glossary of how some terms relate between MongoDB and MySQL (going from MongoDB -> MySQL):
 - collection = table
 - primary = master
 - secondary = slave
 - opLog = binary log for master
 - opLog = relay log for slave (opLog does two things!)

At a high level, vanilla MongoDB replication works as follows:
 - Replication setups, called replica sets, have one primary instance and multiple secondary instances.
 - All writes are made to the primary instance, and replicated asynchronously to the secondary instances.
 - The secondary instances are read-only. To modify a secondary instance, one must take the secondary out of the replica set.
 - If the primary goes down for some reasons, one of the secondaries gets promoted to be the new primary. In other words, they have automatic failover. Whatever data that was on the primary that did not make it to the secondaries is lost.

## Basic Vanilla MongoDB replication algorithms

### Simple Replication

First, some notes on the data:
 - On the primary, the replication data is stored in a collection that is called the opLog. This is the first big difference between MySQL and MongoDB. In MySQL, the master stores replication data in flat files called the binary log. In MongoDB, this information is stored in another dictionary. Using this in TokuMon, that means writing to the opLog can be done with the same transaction that does the actual work, so keeping the opLog consistent with the state of collections is trivial. In MySQL, two-phase commit is required.
 - The replication is basically row based replication. Individual inserts, updates, and deletes are replicated. If an update statement updates 100 rows, then 100 individual entries are placed in the opLog.
 - Because statements are not transactional, statements write to the opLog as they modify collections. If a crash or error occurs, then nothing is rolled back. What MongoDB ensures is that the state of the opLog reflects the data in the collections.
 - The locking that protects access to the opLog is a collection-level lock. In vanilla MongoDB, all collections are protected by a collection level lock.

When data is inserted into a primary, the following happens:
 - For each row modification (be it insert, delete, or update), the collection is updated
 - The opLog is updated to reflect that change.

As far as the system goes, that data is now in MongoDB. It is yet to be durable and may dissappear on a crash, but the data exists and will not be automatically rolled back.

As data is inserted, somehow threads are aware that there is now new data to be sent to secondaries. I (Zardosht) don't know the exact details of how this is done on the primary, but I don't think it matters. By hook or by crook, data gets sent to secondaries.

Secondaries in MongoDB maintain and use the opLog similar to how MySQL slaves use a relay log. They use it to store replication data that needs to be applied on the secondary. As data is stored in the secondary's opLog, notifications are sent to the primary to say the data has been stored, but not necessarily applied to the secondary's collections. When users run getLastError() with a write concern asking to ensure that data has been replicated to secondaries, this is the assurance they have. They are not assured that the data is queryable on the secondary, they are simply assured that the data is on the secondary and will eventually be queryable.

Secondaries also have multiple threads applying data that appears in the secondary's opLog in parallel. The parallelism is on a per-collection basis. They can do this because they do not have multi statement transactions that touch multiple threads.

Here are some nice design properties that they have:
 - At any given point in time, primaries and secondaries can point to a location in the opLog to note what data their opLog has and what data their collection has. There are no gaps.
 - Upon coming up from a crash, there are no gaps in their opLog. If A comes before B before the crash, and B survives the crash, then A also survived the crash.
 - Because they are not transactional, MongoDB does not get screwed by a large update statement the way that MySQL does with row based replication. Yes, much data is written to the opLog, but because they write it as they do the work, there is not a large stall at the end of the transaction to replicate all of the data the way there is with MySQL.

### Creating a slave

At a high level, here is how a slave is created:
 - the position in the opLog is recorded
 - They iterate over the opLog and all collections, copying them.
 - When the copying to the secondary is complete, they replicate from the primary starting at the recorded position

Here is where the existing replication algorithm depends on the idempotentness of applying opLog data to slaves. Because MongoDB is not transactional, the state of the copied collections is not a snapshot from the time the position in the opLog was recorded. The state of each collection is undefined. However, if playing their opLog is idempotent, then they can start at the recorded position, catch up with the primary, and be assured that their secondary is in sync with their primary.

The requirement of idempotentness has caused them issues and has been difficult to get right.

### Failover

## Important stuff
WE ARE NOT IDEMPOTENT.

## Miscellaneous stuff

 - opLog is a capped collection, so they automatically keep it a certain size
 - fileops is tricky with point in time recovery and with creating a slave
