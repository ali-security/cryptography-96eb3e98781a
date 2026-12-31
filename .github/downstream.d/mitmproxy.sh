#!/bin/bash -ex

case "${1}" in
    install)
        # seal: pinned to the last mitmproxy commit before the 39.0.1 release (2023-02-07); its
        # HEAD is years newer and no longer supports this cryptography release.
        git init -q mitmproxy && git -C mitmproxy fetch -q --depth=1 https://github.com/mitmproxy/mitmproxy 8f780524939e5b9262b4b9c91c35707e11b33495 && git -C mitmproxy checkout -q FETCH_HEAD
        cd mitmproxy
        git rev-parse HEAD
        pip install -e ".[dev]"
        ;;
    run)
        cd mitmproxy
        pytest test
        ;;
    *)
        exit 1
        ;;
esac
