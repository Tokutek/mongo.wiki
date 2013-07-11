How does one migrate a very large database from MongoDB to TokuMX?
If downtime is not an issue, then one simply dumps a quiescent MongoDB and restores it into TokuMX.
However, if one wants to minimize downtime, then one needs run the MongoDB
database and the TokuMX database simultaneously, dump the data from MongoDB,
restore the data into TokuMX, replay the MongoDB oplog to catch the changes 
made to the database since the dump, and then switch the database applications to the TokuMX database.  
We describe this second method in this wiki.

## Dump the MongoDB database
Take a consistent dump of the MongoDB database.
In a replication set (without sharding), all of the nodes eventually have all of the data.
In this configuration, we can take one of the secondary nodes offline and take a consistent dump of its database.
We note this nodes oplog location so that the primary's oplog can be replayed after the dump is restored.

## Restore the database into TokuMX
Restore the database dump into TokuMX.
After the restoration, the TokuMX database is equal to the MongoDB database when the dump was taken.
Since the MongoDB database continued to run after the dump was taken, all of the changes made to the
MongoDB database need to be captured and replayed into TokuMX.
These changes are captured in the MongoDB oplog.

## Replay the MongoDB oplog into TokuMX
M2T is a bridge between MongoDB and TokuMX.
It replays the MongoDB oplog from the time of the MongoDB dump onto TokuMX.

### M2T
M2T is a simple python client retrieves oplog entries from a MongoDB database 
and executes them on a TokuMX database.  In reality, there is no knowledge of TokuMX in M2T.
M2T establishes a connection to the MongoDB database and another connection to the TokuMX database.
It runs a tailable cursor over the oplog in the MongoDB database from either the beginning of time or
a specified timestamp.
It decodes the retrieved oplog entries and executes them on a TokuMX database.
There are 5 types supported.
Insert, delete and update oplog entries get executed as insert operations on a collection in a database.
Command oplog entries get executes a commands on a database.
NOP oplog entries do nothing.
There may be oplog entries that are not currently supported.

### M2T changes
We could store the current oplog location in a TokuMX collection.  This would allow M2T to restart from
its last timestamp.

## Switch database clients from MongoDB to TokuMX
Disconnect the database clients from MongoDB.
Make sure that oplog replay is caught up.
Connect the database clients to TokuMX.

## Questions
What happens if the M2T connections disconnect while replaying the oplog?

Is M2T fast enough?  It is a single threaded python program.

What is the data model of a sharded MongoDB database?