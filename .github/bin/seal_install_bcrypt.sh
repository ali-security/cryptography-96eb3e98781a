#!/bin/sh
# seal: install bcrypt into the tox test env(s) created by `tox --notest`. Only
# the py311-ssh env installs the `ssh` extra, so every other leg skipped the
# bcrypt-backed test_ssh.py tests ("Requires bcrypt module"); installing it
# lets them run. Version from ci-constraints-requirements.txt when pinned there.
set -eux
for py in .tox/*/bin/python .tox/*/Scripts/python.exe; do
    [ -e "$py" ] || continue
    case "$py" in .tox/.pkg*|.tox/.tox*) continue ;; esac
    "$py" -m pip install -c ci-constraints-requirements.txt bcrypt
    "$py" -c "import bcrypt; print('bcrypt', bcrypt.__version__)"
done
