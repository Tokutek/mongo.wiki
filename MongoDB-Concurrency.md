This wiki describes the operational concurrency seen by MongoDB applications within each node.

MongoDB allows concurrent queries on any collection in any database.
* Query database(a).collection(*) || Query database(a).collection(*)
* Query database(a).collection(*) || Query database(b).collection(*)

