This wiki describes the operational concurrency seen by MongoDB applications within each node.

MongoDB allows concurrent queries on any collection in any database.
* Query database(a).collection(*) || Query database(a).collection(*)
* Query database(a).collection(*) || Query database(b).collection(*), a != b

MongoDB does not allow concurrent insertions to the same database.
* Insert database(a).collection(*) blocks Insert database(a).collection(*)

MongoDB does allow concurrent insertions to different databases.
* Insert database(a).collection(*) || Insert database(b).collection(*), a != b

MongoDB does not allow concurrent queries with dropping the collection.
* Query database(a).collection(b) blocks database(a).collection(b).drop



