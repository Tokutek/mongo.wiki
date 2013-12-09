This document describes using partitioned collections and other things to redo how objects are deleted out of the oplog and oplog.refs collections.

# The Problem

Oplog trimming, as of TokuMX 1.3, can be problematic. A background thread deletes oplog entries one by one, and another thread garbage collects the beginning of the oplog to reclaim space. This has the following issues:
 - A non-trivial amount of CPU can be used for this process
 - If the optimizer is behind the deleter thread, and many garbage entries are piled up at the beginning, finding the first row of the oplog can be time consuming
 - Long queries will induce a lot of garbage to pile up at the beginning of the oplog, exasperating the first two issues
 - We still depend on the block allocator to reclaim space. This may not happen immedietely and may be unpredictable, based on the layout of the nodes in the oplog
 - The optimizer thread does nothing to reclaim garbage in the oplog.refs collection. If garbage accumulates in the oplog.refs collection, the user needs to manually do a reIndex to (hopefully) reclaim the space.

# The High Level Solution

At a high level, we want the oplog to be broken up into multiple dictionaries so that once a day (or possibly once an hour), we can just drop a dictionary that represents a day's worth of data (or possibly an hour's worth). This reclaims the space immedietely and cheaply.

We have two high level ideas of how to do this:
 - create a new collection type, called partitioned collections, that are implemented at the NamespaceDetails layer and below. Have the oplog be a partitioned collection.
 - Have replication logic manually do partitioning and manage multiple collections.

The solution that I want to do is hybrid. I want the oplog to be a partitioned collection that is implemented at the NamespaceDetails layer and below, and have the oplog.refs collection be broken into multiple collections that are managed manually. Here are the reasons.

The oplog is a bit of a user facing collection. Users, and tests, are used to querying it to get results. Changing it to something that is manually managed by replication and tests seems to be more effort. Also, such a change will make it difficult, if not impossible, to have TokuMX 1.3 servers replicate from these servers, making upgrade more challenging. Implementing a partitioned collection also seems easier to unit test.

The oplog.refs collection however, would be more challenging to make partitioned, namely because it is difficult to realize when a partition can be dropped, as we need to know what portions of the oplog are referencing what portions of oplog.refs. The relationship is not linear. That is, given two GTIDs that have references in oplog.refs, the larger GTID may be referencing a portion of oplog.refs that comes before the smaller GTID. I think this problem becomes easier with some manual management.

So, the oplog is a partitioned collection, with each partition storing roughly a day's worth of oplog data. Every day, a new partition is created for the new data, and the oldest partition is dropped. Cursors over the partitioned collection will seamlessly transition from one collection to another under the covers.

Oplog.refs will be broken up into multiple collections. Each entry in the oplog that has a reference will also have a string referencing the ns where the reference lives. Each oplog.refs collection used will maintain the highest GTID that is using its as a reference. To drop one of these collections, the minimum GTID found in the oplog must be greater than the highest referenced GTID. More details of this follow below.

# Solution Details

## Partitioned Collections

### What they are

Let's first address what the oplog will become. We add a new collection type called "partitioned collections". The concept is what it sounds:
 - underneath the covers, the collection will be broken into smaller logical collections, that are partitioned.

Here are the rules for the partitioned collection. Most of this is for simplicity of the project on the first go around. If we want to expand partitioned collections into a more fully featured, um, feature, we can expand on these and find solutions.
 - There are no secondary indexes. Only the _id index. Secondary indexes are a nice feature for down the road.
 - Collections must be partitioned on the _id index, and the _id index must be the primary key. This is for simplicity. A different primary key means maitaining a secondary index on the _id index.
 - No index creation, no index drops, no hot indexes. This comes from the above bullet points.
 - No fast updates. Honestly, this is laziness. There is likely no real reason why this wouldn't "just work".
 - No other fancy features that I can't think of at the moment.

By definition, partitioned collections have N partitions to define where the data resides. Each partition has an inclusive upper bound value for its data. The last partition has an upper bound of infinity. So, suppose partition 'i' has a defined upper bound of 'M_i'. All keys 'k' in partition 'i' have the property such that 'M_i-1' < k <= 'M_i'. As an example, if we have 5 partitions, with upper bounds of 10, 20, 30, 40, and infinity, and we had keys of 1 to 50. Documents 1 through 10 would be in the first partition, 11-20 in the second, 21-30 in the third, etc...

The number of partitions must be something "reasonable", as reads and writes need to do a binary search on the partitions before finding the appropriate partition to operate on. As a result, having 100 or 1000 partitions is probably fine. Having 1 million may not be.

Partitioned Collections will have two additional basic commands for manipulating the collection:
 - dropPartition. Self-explanatory
 - addPartition. This adds a partition at the end. The user can define the bound capping the previous partition, so long as it is greater than or equal to the max document in the previous partition.
These commands cannot run in multi-statement transactions. We can probably make it work, but I don't want to focus on that effort, nor do I want to commit to it.

There will also be miscellaneous commands for querying the state of the partitioned collection, such as how many partitions exist, what they are called, what their bounds are, etc... These can be figured out as we develop the feature.

### How they work

Partitioned collections will have a metadata dictionary describing the state of the partitions. Additionally, they will also have an in-memory data structure holding this same information. The reason for this is speed of finding the appropriate partition for operations. This is similar to what we already have in place for normal collections.

Underneath the covers, partitioned collections will subclass the following:
 - NamespaceDetails
 - IndexDetails
 - Cursor (or maybe IndexCursor, not sure which)

Basically, partitioned collections need their own implementation of these objects. The NamespaceDetails subclass will do the following:
 - disable the operations we mentioned above, like adding/dropping an index.
 - write new methods for insert, delete, and update. The old methods use the XXX_multiple API. These will need to be overwritten.

The IndexDetails subclass will be associated with the sole _id index and maintain the following:
 - an actual IndexDetails for each partition. Whether each of these are opened when the collection is opened, or opened lazily is not yet determined.
 - a reference to the metadata dictionary on disk for maintaining partition info
 - implementations of update/delete/insert that the NamespaceDetails subclass will use
 - modify other methods if necessary (like whatever deletes or drops the collection)

The Cursor subclass will have knowledge of the metadata of the partition, and implement a cursor on top of other IndexCursors. Somehow, the special optimizations like count cursors will have to be disabled for partitioned collections. I have not dived too deep into the code yet to learn how to do this. I have not looked into the subclassing of cursors deep enough to know how other things like IndexScanCursor or BasicCursor would interact here. 
But the idea is simple. Any cursor that is to run over a partitioned collection will, underneath the covers, create a PartitionedCursor (or some other name). The implementation of PartitionedCursor will be smart enough such that when one partition ends, to continue scanning the next appropriate partition. To make it simpler, we can make the PartitionedCursors never use FieldRangeVectors underneath. The underlying cursors they use can all have start/end bounds, and the PartitionedCursor will prune out rows that don't match the passed in bounds. This will make queries more inefficient, but for the first go, should be correct and good enough.
 
The commands addPartition and dropPartition will be treated as schema changes, and will hold write locks throughout their duration, similar to dropIndex. They will not work in multi-statement transactions. Just to reiterate, this decision is out of current laziness. We can likely one day easily support these operations in a multi-statement transaction.

Another question to address is how widely we will support partitioned collections. If we are to allow any collection to be partitioned, then we have to support the replication of addPartition and dropPartition. If not, we can restrict their usage to the local database.

The cloner will also need to change to support partitioned collections. I have not given much thought to this problem.

## Breaking Up oplog.refs

## Changes to Replication Using These New Tools

### Normal Replication

### Initial Sync

## Upgrade Challenges

THIS DOCUMENT IS NOT YET COMPLETE!!!!!!