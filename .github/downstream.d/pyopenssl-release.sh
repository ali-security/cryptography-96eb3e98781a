#!/bin/bash -ex

case "${1}" in
    install)
        # seal: the newest pyOpenSSL release at the 39.0.1 release (2023-02-07); the live
        # PyPI JSON now reports a 2026 release that no longer supports this cryptography.
        VERSION="23.0.0"
        git clone https://github.com/pyca/pyopenssl
        cd pyopenssl
        git checkout "$VERSION"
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
