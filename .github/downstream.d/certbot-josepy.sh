#!/bin/bash -ex

case "${1}" in
    install)
        # seal: pinned to the last josepy commit before the 39.0.1 release (2023-02-07); its
        # HEAD is years newer and no longer supports this cryptography release.
        git init -q josepy && git -C josepy fetch -q --depth=1 https://github.com/certbot/josepy 3e936853a12123b2a9d5b16fa99874d872826a9d && git -C josepy checkout -q FETCH_HEAD
        cd josepy
        git rev-parse HEAD
        # seal: the installer now installs Poetry 2.x, which dropped `poetry export`; pin the
        # Poetry release current on the 39.0.1 release day (2023-02-07).
        curl -sSL https://install.python-poetry.org | python3 - --version 1.3.2
        "${HOME}/.local/bin/poetry" export -f constraints.txt --dev --without-hashes -o constraints.txt
        pip install -e . pytest -c constraints.txt
        ;;
    run)
        cd josepy
        pytest tests
        ;;
    *)
        exit 1
        ;;
esac
