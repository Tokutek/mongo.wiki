# TokuMon Versioning

This document describes the process for versioning a new release and the ongoing procedures and workflows (branches and tags) around release engineering.

## Definitions and general practices

### Versioning

We follow the guidelines of [semver.org][semver].  Mostly so far this means using the `-pre-` suffix for pure development versions, and the `-rc.N` suffix for release candidates.

The version is made of two parts, the "upstream" part (2.2.0) and the "tokutek patch" part (0.0.4).  These are stored separately in the binaries and are sometimes combined into a single version string (2.2.0-tokutek-0.0.4).  We apply [semver][semver] to the "tokutek patch" part.

The version information is stored in [src/mongo/util/version.cpp](http://github.com/Tokutek/mongo/blob/master/src/mongo/util/version.cpp).

### Tagging

We use annotated git tags to mark releases, where the tag name is the tokutek patch version and the annotation is the combined version.  Some day we may want to sign our tags.

### Branching

The `master` branch is considered to be a prerelease of the least unreleased minor version, with patch version 0.  So when our most recent release is `3.4.5`, `master` will be considered to be on release `3.5.0-pre-`.

For each minor version `X.Y`, there is a branch `releases/X.Y` that was branched from master at version `X.Y.0-rc.0`, and contains the history of patches, version bumps, and tags for all patch versions in that series.

### NEWS file

We provide a [NEWS file](http://github.com/Tokutek/mongo/blob/master/distsrc/NEWS) that contains a user-friendly log of changes for each version.  It's best to update this with new features before making a new release branch, preferably as the features are added.  The NEWS file is in [asciidoc][asciidoc] format.

[asciidoc]: http://www.methods.co.nz/asciidoc/ "AsciiDoc"
[semver]: http://semver.org "Semantic Versioning"

## Release process

### Patch version release

We'll use the following example: assume a bug is found that is present in both versions `3.1.4` and `3.4.5`.  We need to fix the bug on a branch, test the fix, merge it to both the `3.1` series and the `3.4` series, bump the patch versions of both series, and make new builds.

1. First, make a branch from the oldest minor version branch:
```sh
$ git checkout releases/3.1
$ git checkout -b bugs/nasty-bug-1
```
2. Fix the bug on this branch, and do any manual testing you need to do.
```sh
$ emacs src/whatever
$ scons something
$ git add src/whatever
$ git commit -m "fixing nasty-bug-1"
```
3. Merge this bugfix to all affected minor version branches, including master if it's affected:
```sh
$ git checkout releases/3.1
$ git merge bugs/nasty-bug-1
$ git checkout releases/3.4
$ git merge bugs/nasty-bug-1
$ git checkout master
$ git merge bugs/nasty-bug-1
$ git push origin releases/3.1; git push origin/releases/3.4; git push origin master
```
4. For each minor version, make a `-rc.0` version bump, including a tag, and do a full build and test (see [[Testing]]).
```sh
$ git checkout releases/3.1
$ emacs src/mongo/util/version.cpp  # change "3.1.7" to "3.1.8-rc.0"
$ git add src/mongo/util/version.cpp
$ git commit -m "2.2.0-tokutek-3.1.8-rc.0"
$ git tag -a -m "2.2.0-tokutek-3.1.8-rc.0" 3.1.8-rc.0
$ git push origin releases/3.1; git push origin refs/tags/3.1.8-rc.0
$ # ... same for releases/3.4
```
5. If the release candidates don't pass, fix them in `bugs/nasty-bug-1` and return to step 3, this time making `-rc.1`.
6. When the release candidate is good, do one more version bump, this time to a full patch release, followed by a version bump to the prerelease for the next patch release:
```sh
$ git checkout releases/3.1
$ emacs src/mongo/util/version.cpp  # change "3.1.8-rc.0" to "3.1.8"
$ git add src/mongo/util/version.cpp
$ git commit -m "2.2.0-tokutek-3.1.8"
$ git tag -a -m "2.2.0-tokutek-3.1.8" 3.1.8
$ git push origin refs/tags/3.1.8
$ emacs src/mongo/util/version.cpp  # change "3.1.8" to "3.1.9-pre-"
$ git add src/mongo/util/version.cpp
$ git commit -m "2.2.0-tokutek-3.1.9-pre-"
$ git push origin releases/3.1
$ # ... same for releases/3.4
```

### Major/minor version release

This is roughly the same in terms of making a release candidate, tagging, testing, etc. except that we have to make a new `releases/X.Y` branch from master.  Take the example of releasing `3.5.0`.  We're starting with `master` at `3.5.0-pre-`:

1. Make the new branch:
```sh
$ git checkout master
$ git checkout -b releases/3.5
```
2. Do the first release candidate version bump, and also do a version bump for `master`:
```sh
$ emacs src/mongo/util/version.cpp  # change "3.5.0-pre-" to "3.5.0-rc.0"
$ git add src/mongo/util/version.cpp
$ git commit -m "2.2.0-tokutek-3.5.0-rc.0"
$ git tag -a -m "2.2.0-tokutek-3.5.0-rc.0" 3.5.0-rc.0
$ git push origin releases/3.5; git push origin refs/tags/3.5.0-rc.0
$ git checkout master
$ emacs src/mongo/util/version.cpp  # change "3.5.0-pre-" to "3.6.0-pre-"
$ git add src/mongo/util/version.cpp
$ git commit -m "2.2.0-tokutek-3.6.0-pre-"
$ git push origin master
```
3. Continue working on `releases/3.5`, building and testing, adding fixes on a `bugs/` branch that get merged to both `master` and `releases/3.5`, and adding new release candidates until all tests pass.
4. Do one more version bump to `3.5.0` and tag it, then do a bump to `3.5.1-pre-` to get ready for the first patch release.