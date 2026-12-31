#!/bin/bash -ex

case "${1}" in
    install)
        # seal: pinned to the last pyopenssl commit before the 39.0.1 release (2023-02-07); its
        # HEAD is years newer and no longer supports this cryptography release.
        git init -q pyopenssl && git -C pyopenssl fetch -q --depth=1 https://github.com/pyca/pyopenssl 23d990e95812c45c9a0ee1fc9b501a90ae9425aa && git -C pyopenssl checkout -q FETCH_HEAD
        cd pyopenssl
        git rev-parse HEAD
        pip install -e ".[test]"
        ;;
    run)
        cd pyopenssl
        pytest tests
        ;;
    *)
        exit 1
        ;;
esac
