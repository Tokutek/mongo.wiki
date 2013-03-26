This document describes how to run the tests we know how to run.

# C++ unit tests

The tests in [src/mongo/dbtests](http://github.com/Tokutek/mongo/tree/master/src/mongo/dbtests) are unit tests that create a binary named `test`.

You can build it with `scons test` and run it with `./test`.  It needs write access to `/tmp/unittest` which is a pain.

You can build and run it with `scons smoke`.

There are also some unit tests you can run with `scons smokeCppUnittests` but they are not very numerous, they are either very new or have been abandoned.

# Javascript tests

The tests in [jstests](http://github.com/Tokutek/mongo/tree/master/jstests) are tests that get run through the `mongo` shell against a running `mongod` server.

You need python 2.6 and pymongo installed to use the `smoke.py` driver.  To install pymongo, you can check out [mongo-python-driver-2.4.2][pymongo] and run `python2.6 setup.py --with-c-ext install --user`.

To run them all, build everything (`scons .` at the top of the repo) and run [buildscripts/smoke.py](http://github.com/Tokutek/mongo/tree/master/buildscripts/smoke.py) on the `js` suite:
```sh
mongo $ mkdir -p smoke
mongo $ python2.6 buildscripts/smoke.py --smoke-db-prefix=smoke --continue-on-failure --quiet js
```

You can also run individual tests by starting a server (in `gdb` if you want) and executing the javascript file with the `mongo` shell:
```sh
mongo $ nohup ./mongod --logpath=mongod.log --port NNNNN &
mongo $ ./mongo --port NNNNN jstests/foo_test.js
```

Or, you can paste the javascript into the shell line-by-line.

# Python driver tests

If you check out [mongo-python-driver-2.4.2][pymongo] you can run its test suite against a running `mongod` server:
```sh
mongo-python-driver-2.4.2 $ python2.6 setup.py test
 -OR-
mongo-python-driver-2.4.2 $ nosetests  # if you have nose installed
```

The environment variables `DB_IP` (default `127.0.0.1`) and `DB_PORT` (default `27017`) determine with which server the python tests try to communicate, so you can run tests on another machine this way.

# Ruby driver tests

If you check out [mongo-ruby-driver](http://github.com/Tokutek/mongo-ruby-driver), you can run its test suite against a running `mongod` server.

First, you may need to install some gems as dependencies, then run `rake test`:
```sh
mongo-ruby-driver $ gem install bundler
mongo-ruby-driver $ bundle install       # uses bundler to install dependencies
mongo-ruby-driver $ rake test
```

The environment variables `MONGO_RUBY_DRIVER_HOST` (default `localhost`) and `MONGO_RUBY_DRIVER_PORT` (default `27017`) determine with which server the ruby tests try to communicate, so you can run tests on another machine this way.

[pymongo]: http://github.com/Tokutek/mongo-python-driver-2.4.2
