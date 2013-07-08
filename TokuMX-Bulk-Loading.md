# Introduction
We wish to improve the user experience with importing bulk data. Straight inserts into TokuMX collections are fast, but the fractal tree bulk loader is faster due to multithreading, especially when secondary indexes are defined before the import.

# Design
Introduce a bulk load mode to the Client object. Clients enter bulk load mode with a list of collections. Bulk load mode begins a multi-statement transaction (if necessary) and table locks each collection. Once locked, the empty collections will utilize a bulk loader for future inserts from the calling Client. They may not be updated, queried, or deleted from. Non-empty collections will not utilized a bulk loader and have no query/update/delete restriction. Importing into non-empty collections is not recommended, but it should be supported to preserve existing workflows. It is up to Tokutek and friends to convince users to bulk load into empty collections for performance.

# API
db.runCommand({ 'beginLoad' : [ 'coll1' , ... ] })

...

db.runCommand({ 'commitLoad' : 1 })

OR

db.runCommand({ 'abortLoad' : 1 })

# Example workflow
db.coll1.drop();

db.coll2.insert({ z: 1 })

db.coll1.ensureIndex({ a: 1 })

db.coll1.ensureIndex({ b: 1 })

db.runCommand({ 'beginLoad' : [ 'coll1', 'coll2' ] })

db.coll2.insert({ z: 100 }) // does not utilize a loader, just uses inserts. queries are ok.

db.coll1.insert({ a: 101, b: 102 }) // utilizes a loader for all in dexes. queries are not ok.

db.runCommand({ 'commitLoad' : 1 })

// queries are now ok for both

# Issues
- Collections under-going bulk load must not be the target of an ensureIndex. We can maintain a bit in the NamespaceDetails that a bulk load is in progress and index build attempts will fail. This bit is protected by the DBWrite lock.
- Big transactional imports and replication are going to be a problem. On commit, there will be a massive oplog entry to process. New transactions will not get processed to secondaries until the big txn finishes (which can take a very long time).
- Loads into a sharded environment will need to run the begin/abort load commands on each shard in the cluster since client inserts will be routed to any one of the shards by the mongos process. Further, the balancer will need to be disabled during load.
- Replication write concern won't work on a per-insert basis if everything is done in one transaction. This matters because the mongoimport and mongorestore tools allow users to specify what the write concern should be during load.
- The mongoimport and mongorestore tools allow users to upsert backed up data into collections that already have data. The loader can't be used here since the tree isn't searchable until it's finished building.


# Testing
- TODO: Figure this out

# Action items
- Enhance the ydb put multiple API to support multiple secondary keys per primary row
- Modify mongoimport / mongorestore.
- Later: More parallelism in the fractal tree bulk loader? Performance measurements will tell.