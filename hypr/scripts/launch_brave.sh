#!/bin/bash

# Check if the NetShare proxy file exists
if [ -f /tmp/ns_proxy ]; then
    # Read the variables into this script's environment
    source /tmp/ns_proxy
fi

# Launch Brave and pass along any extra arguments
brave "$@"
