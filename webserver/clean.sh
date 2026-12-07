#!/bin/sh
# clean.sh — removes build artifacts from the package folder
# (generated apkg.xml / apkg.sign after mksapkg has packed the .bin).

rm -f apkg.xml apkg.sign apkg_tar_tmp.tgz ../apkg_header_tmp
exit 0
