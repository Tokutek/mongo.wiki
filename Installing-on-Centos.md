Installing on Centos
====================

Binary packages of TokuMX Community and Enterprise editions are available
for Centos 6.  The packages come in three components:

 * `tokumx` contains the `mongo` client shell and various tools like
   `mongoimport` and `mongoexport`.
 * `tokumx-common` contains the Fractal Tree indexing libraries and some
   documentation.
 * `tokumx-server` contains the `mongod` database server and the `mongos`
   routing server.

Installation
------------

 1. For a full installation, download all three packages from the
    [community][ce-download] or [enterprise][ee-download] download page.

    You should have these files in your current directory:

        $ ls tokumx*.rpm
        tokumx-1.4.0-1.el6.x86_64.rpm  tokumx-common-1.4.0-1.el6.x86_64.rpm  tokumx-server-1.4.0-1.el6.x86_64.rpm

 1. Install the downloaded packages with `yum`.

        $ sudo yum install tokumx*.rpm

[ce-download]: http://www.tokutek.com/products/downloads/tokumx-ce-downloads/ 
[ee-download]: http://www.tokutek.com/products/downloads/tokumx-ee-downloads/ 

Running the server
------------------

If migrating from an existing MongoDB installation, copy any relevant
configuration from `/etc/mongodb.conf` to `/etc/tokumx.conf`.

To migrate your existing data to TokuMX, start here:
[[Migrating from MongoDB]]

 1. To control the `mongod` data server, use `service`:

        $ sudo service tokumx start
        $ sudo service tokumx restart
        $ sudo service tokumx stop

 1. To enable TokuMX on boot, use `chkconfig`:

        $ sudo chkconfig tokumx on
        $ sudo chkconfig tokumx off

Connecting to TokuMX
--------------------

Use the `mongo` shell:

    $ mongo
    TokuMX mongo shell v1.4.0-mongodb-2.4.9
    connecting to: test
    Welcome to the TokuMX shell.
    For interactive help, type "help".
    For more comprehensive documentation, see
    	http://docs.mongodb.org/
    and the TokuMX Users' Guide available at
    	http://www.tokutek.com/products/downloads/tokumx-ce-downloads/
    Questions? Try the support group
    	http://groups.google.com/group/tokumx-user
    > db.serverBuildInfo().tokumxVersion
    1.4.0
