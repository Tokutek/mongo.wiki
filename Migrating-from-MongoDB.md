Migrating from MongoDB
======================

TokuMX stores all data on disk differently from basic MongoDB, this is key to
its performance benefits.  Therefore, TokuMX cannot use existing MongoDB
data files---all MongoDB data must be migrated to the TokuMX data format.

There are many strategies for migrating data, and choosing the right one
depends on your current MongoDB installation and your application's
availability requirements.  Single servers, replica sets, and sharded
clusters can all be converted to TokuMX but the process is different for
each.

### Offline vs. online migration

If your application can afford downtime, an offline migration is the best
choice, because it will be simpler and faster overall.

If an offline migration will take too long for your application to afford,
then you can do an online migration.  These procedures require that
MongoDB is running with replication, because a major part of the migration
process involves tailing the MongoDB oplog and replaying operations on the
TokuMX cluster to keep the clusters in sync until the application can be
switched over.

Read more in [[Migrating Replica Sets]].

### Strategies

The following guides describe the possible migration strategies:

 * [[Single server|Migrating Single Server]]
 * [[Replica sets|Migrating Replica Sets]]
   - [[Offline|Migrating Replica Set Offline]] (with downtime)
   - [[Online|Migrating Replica Set Online]] (without downtime)
 * [[Sharded clusters|Migrating Sharded Clusters]]
   - [[Offline, individual shards|Migrating Sharded Cluster Offline Individual Shards]]
   - [[Offline, all data at once|Migrating Sharded Cluster Offline All Data]]
   - [[Online|Migrating Sharded Cluster Online]]
