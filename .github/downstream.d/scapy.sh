#!/bin/bash -ex

case "${1}" in
    install)
        # seal: pinned to the last scapy commit before the 39.0.1 release (2023-02-07); its
        # HEAD is years newer and no longer supports this cryptography release.
        git init -q scapy && git -C scapy fetch -q --depth=1 https://github.com/secdev/scapy e834fa305fba6700171483c51faca5a3163a2d41 && git -C scapy checkout -q FETCH_HEAD
        cd scapy
        git rev-parse HEAD
        # Pin virtualenv until https://github.com/secdev/scapy/pull/3862 is merged
        pip install tox 'virtualenv<20.18'
        ;;
    run)
        cd scapy
        # this tox case uses sitepackages=true to use local cryptography
        tox -qe cryptography
        ;;
    *)
        exit 1
        ;;
esac
