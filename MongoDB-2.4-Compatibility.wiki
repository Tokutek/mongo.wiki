This page is a list of features/improvements in MongoDB 2.4, with their statuses w.r.t. inclusion in TokuMX.  The basis for this list is http://docs.mongodb.org/manual/release-notes/2.4-overview/.

### Developer Productivity

- [ ] Aggregation Framework refinements....
  - [x] significant performance improvements
    - fixed in #517 (master)
  - [x] additional support for binary data
    - fixed in #517 (master)
  - [ ] support for $geoWithin and $near geospatial queries
    - not needed without geospatial indexes
  - [x] improved string concatenation with the new $concat operator
    - fixed in #517 (master)
  - [x] and improved date calculation semantics.
    - fixed in #517 (master)
- [ ] Geospatial enhancements
  - [ ] support new use cases with support for polygon intersection queries (with $geoIntersects),
  - [ ] support for GeoJSON, and an improved spherical model.
- [ ] Text search
- [ ] New $setOnInsert update operator supports specifying fields to add only on insert and upsert operations.
  - see #279

### Ease of Operations

- [x] Hashed indexes and shard keys provide simple, even distribution for reads and writes. Learn more about hashed indexes and shard keys.
  - fixed in #24 (1.0.0)
- [x] New serverStatus metrics including a working set analysis tool makes capacity planning easier for operations teams.
  - these changes don't work with the tokumx storage system, we have alternative analysis tools (see `db.engineStatus()`)
- [x] More control for operators with the ability to terminate indexing operations with automatic resource cleanup.
  - all DDL operations, including index builds, are transactional and are therefore cleaned up automatically when terminated

### Improved Performance

- [x] V8 JavaScript engine offers better performance and concurrency with JavaScript based actions including those using the $where query operator as well as mapReduce and eval.
  - fixed in #517 (master)
- [x] Improvements to count provide dramatically faster count operations. Counting is now up to 20 times faster for low cardinality index based counts.
  - fixed in #284 (1.1.0)
- [ ] Significant optimizations to $elemMatch when using a multi-key index.
  - see [SERVER-3104](https://jira.mongodb.org/browse/SERVER-3104)

### More Robust Security

- [ ] Role-Based privileges allow organizations to assign more granular security policies for server, database and cluster administration.
  - see [SERVER-7115](https://jira.mongodb.org/browse/SERVER-7115)
- [ ] Kerberos authentication mechanism in MongoDB Enterprise.

