Currently, for users to get a good experience with TokuMX sharding, the shard key needs to be clustering. Some reasons are:
 - migrations can perform range queries on the clustered shard key, reducing I/O
 - single shard queries are range queries on the shard key.
 - Much easier to estimate chunk size by using new fractal tree APIs

The downside is that the user is forced to have two clustering keys, the _id index and the shard key. This reduces the compression a user can see by up to a factor of 2.

We want to find a way to get this compression back, and have only one clustering index.

The problem that I (Zardosht) see is that the collections all assume that the _id index is the index that references the entire document. Put another way, the _id index is the reference index. It is the index used by non-clustering secondary keys to reference the entire document. Theoretically, any clustering index that has the following properties can be the reference index (with some restrictions that we will get to later).

Currently, the _id index has the following properties (outside of capped collections, or “natural order” collections, which we’ll leave out of the discussion for now):
 - it must exist
 - it must be unique
 - the index cannot be multi-key or sparse
 - it must be the reference index

I (Zardosht) propose we decouple the _id index from the reference index. That is, any clustering key with the following properties may be the reference index:
 - exists at create time
 - can never be dropped
 - is not multi-key ← needed for hot indexing
 - is not sparse ← the point of this is that every document inserted will generate some key for the reference index

Here are the rules for indexes:
 - the _id index still exists, and is still unique. It just may not be the reference index any longer
 - if the reference index is the _id index, things work just as they do today
 - but if the reference index is not the _id index:
  - the key in the reference index is the defined key concatenated with the _id
  - the key in the _id index is the _id concatenated with the reference index
 - all non-id (clustering, non-clustering, reference) indexes are the defined key and the reference index’s associated key concatenated together.
 - if the key is clustering, the val is the entire document, if the key is not clustering, the val is empty

At a high level, these properties stay the same: secondary indexes that are not the reference index are still created the same way, they are the concatenation of the defined key and the reference index. It just so happens that today, the reference index is always the unique _id index. With this proposal, the reference index may be another clustering index and we tweak the algorithm of how to create the reference index from “just use the _id” to “either use the _id or tack on the _id to the defined key”.

So, as an example, if we have a collection where the field ‘a’ is the reference index, and we have a non-clustering secondary index on ‘b’, then keys in that index will contain (b, a, _id). The “reference index” will be (a, _id). The _id index will be (_id, a, _id), which is the concatenation of the _id field and the reference index.

I’m hoping we can implement this completely at the NamespaceDetails layer. No one above NamespaceDetails, outside of possibly some createCollection command, needs to know about this layout of data.

Here are the “gotchas”/code changes that I can think of as of now (without reading code):
cursors/findByID needs to change
 - XXX_multiple will probably need to change
 - descriptors and generate_row_for_put will need to change, and probably get a new case added for the _id index when the reference index is not the _id)
 - The reference index cannot be multi-key, as the reference index will be the “source” db for hot indexing and hot indexing assumes that it is not multi-key.
 - The reference index cannot be sparse, as it must have a defined key for each document inserted.
 - The reference index needs to be defined at createCollection time

I hope the benefits of this for sharding are self-evident. We can make the shard key the reference index on individual shards. This does require a user to shard the collection at the beginning, and not create a “normal” collection and decide to shard it after it has loaded data.
