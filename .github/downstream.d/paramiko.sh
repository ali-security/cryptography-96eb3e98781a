#!/bin/bash -ex

case "${1}" in
    install)
        # seal: pinned to the last paramiko commit before the 39.0.1 release (2023-02-07); its
        # HEAD is years newer and no longer supports this cryptography release.
        git init -q paramiko && git -C paramiko fetch -q --depth=1 https://github.com/paramiko/paramiko f45df8274c4b1592ba07383bb11583f7c5562a38 && git -C paramiko checkout -q FETCH_HEAD
        cd paramiko
        git rev-parse HEAD
        pip install -e .
        # seal: dev-requirements.txt pins codecov==2.1.12 (coverage upload client), which was
        # removed from PyPI in 2023; install the rest of the file unchanged.
        grep -v '^codecov' dev-requirements.txt > /tmp/seal-paramiko-dev-requirements.txt
        pip install -r /tmp/seal-paramiko-dev-requirements.txt
        # seal: provide a Kerberos KDC and the gssapi/k5test packages so paramiko's
        # GSS-API tests (test_gssapi, test_kex_gss, test_ssh_gss) run against a
        # throwaway k5test realm instead of skipping.
        sudo apt-get update -q
        sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -q krb5-kdc krb5-admin-server krb5-user libkrb5-dev
        pip install pyasn1 gssapi k5test
        ;;
    run)
        cd paramiko
        # https://github.com/paramiko/paramiko/issues/1927
        inv test || inv test
        set +x
        echo "=== seal deselect report (paramiko) ==="
        echo "DESELECTED tests marked @slow: paramiko's own tasks.py test task adds -m 'not slow' by default, and upstream cryptography's downstream job runs exactly 'inv test'"
        ;;
    *)
        exit 1
        ;;
esac
