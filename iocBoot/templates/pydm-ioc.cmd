#! /bin/bash

# Setup the common directory env variables
if [ -e      /reg/g/pcds/pyps/config/common_dirs.sh ]; then
	source   /reg/g/pcds/pyps/config/common_dirs.sh
elif [ -e    /afs/slac/g/pcds/pyps/config/common_dirs.sh ]; then
	source   /afs/slac/g/pcds/pyps/config/common_dirs.sh
fi

# TODO: use this to fix conda version to a specific release
#PCDS_CONDA_VER=<version>

source /cds/group/pcds/pyps/conda/pcds_conda

$$LOOP(DEVICE)
pydm -m "BASE=$$BASE" "$$IOCTOP/screens/ups.ui" &
$$ENDLOOP(DEVICE)