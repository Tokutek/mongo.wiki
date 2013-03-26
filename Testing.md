This document describes how to run the tests we know how to run.

# C++ unit tests

The tests in [src/mongo/dbtests](http://github.com/Tokutek/mongo/tree/master/src/mongo/dbtests) are unit tests that create a binary named `test`.

You can build it with `scons test` and run it with `./test`.  It needs write access to `/tmp/unittest` which is a pain.

You can build and run it with `scons smoke`.

There are also some unit tests you can run with `scons smokeCppUnittests` but they are not very numerous, they are either very new or have been abandoned.

# Javascri
