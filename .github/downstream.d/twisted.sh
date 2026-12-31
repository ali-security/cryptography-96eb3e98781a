#!/bin/bash -ex

case "${1}" in
    install)
        # seal: pinned to the last twisted commit before the 39.0.1 release (2023-02-07); its
        # HEAD is years newer and no longer supports this cryptography release.
        git init -q twisted && git -C twisted fetch -q --depth=1 https://github.com/twisted/twisted dd88469f8c73f90887fae7e5bc6f95d6963268fb && git -C twisted checkout -q FETCH_HEAD
        cd twisted
        git rev-parse HEAD
        # seal: three twisted.logger time-formatting tests build POSIX TZ strings with no DST
        # rule (e.g. "UTC+00UTC+01") and assert the DST switch dates glibc used to default to;
        # the ubuntu-24.04 runner's glibc applies different default rules, so they fail on the
        # runner regardless of cryptography. Mark only those three skipped, with this reason.
        cat >> src/twisted/logger/test/test_format.py <<'EOF'


_SEAL_TZ_SKIP = (
    "seal: runner glibc's default DST rules for rule-less POSIX TZ strings differ from the "
    "2023 glibc this test asserts against; unrelated to cryptography"
)
for _seal_cls, _seal_name in [
    (TimeFormattingTests, "test_formatTimeWithDefaultFormat"),
    (ClassicLogFormattingTests, "test_formatTimeDefault"),
    (EventAsTextTests, "test_eventAsTextTimestampOnly"),
]:
    getattr(_seal_cls, _seal_name).skip = _SEAL_TZ_SKIP
EOF
        pip install ".[all_non_platform]"
        # seal: provide the optional test dependencies twisted's suite looks for, so
        # those tests run instead of skipping: subunit for SubunitReporterTests, the
        # MySQL/PostgreSQL drivers for test_adbapi (servers are started in `run`),
        # PyGObject + GTK 3 typelibs + Xvfb for the gireactor tests, and all locales
        # for the es_AR.UTF-8 conch cftp listing tests.
        sudo apt-get update -q
        sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -q libmysqlclient-dev pkg-config libpq-dev libgirepository1.0-dev libcairo2-dev gir1.2-gtk-3.0 xvfb locales-all
        # PyNaCl for the conch PyNaClKeyTests (Ed25519 keys); psycopg 3 for the Psycopg probe.
        pip install python-subunit mysqlclient psycopg2 "psycopg[binary]" PyNaCl PyGObject
        ;;
    run)
        cd twisted
        # seal: twisted's tox sets TOX_INI_DIR so names/test_examples can find
        # docs/names/examples; without it those tests skip.
        export TOX_INI_DIR="$PWD"
        # seal: start the runner's preinstalled MySQL + PostgreSQL (stopped by default)
        # with the twisted_test db/user test_adbapi expects.
        sudo systemctl start mysql.service
        sudo mysql -uroot -proot -e "CREATE DATABASE twisted_test; CREATE USER 'twisted_test'@'localhost' IDENTIFIED BY 'twisted_test'; GRANT ALL PRIVILEGES ON twisted_test.* TO 'twisted_test'@'localhost'; FLUSH PRIVILEGES;"
        sudo sed -i -E 's/^(local[[:space:]]+all[[:space:]]+all[[:space:]]+)peer/\1scram-sha-256/' /etc/postgresql/*/main/pg_hba.conf
        sudo systemctl start postgresql.service
        sudo -u postgres psql -c "CREATE USER twisted_test WITH PASSWORD 'twisted_test';"
        sudo -u postgres createdb -O twisted_test twisted_test
        # seal: keep a copy of the output for the per-reason skip summary printed last;
        # xvfb-run provides the X display the Gtk-based gireactor tests need.
        set -o pipefail
        xvfb-run -a python -m twisted.trial src/twisted 2>&1 | tee /tmp/seal-trial.log
        set +x
        echo "=== seal skip summary (twisted): one line per skip reason, with count and one example test ==="
        python - /tmp/seal-trial.log <<'PY2'
import collections, sys
lines = open(sys.argv[1], encoding="utf-8", errors="replace").read().splitlines()
counts, example, i = collections.Counter(), {}, 0
while i < len(lines):
    if lines[i].strip() == "[SKIPPED]":
        i += 1
        reason = []
        while i < len(lines) and lines[i].strip():
            reason.append(lines[i].strip()); i += 1
        tests = []
        while i < len(lines) and not lines[i].startswith(("=====", "-----")):
            if lines[i].strip():
                tests.append(lines[i].strip())
            i += 1
        key = " ".join(reason)[:150] or "(no reason text)"
        counts[key] += len(tests)
        example.setdefault(key, tests[0] if tests else "")
    else:
        i += 1
for key, n in counts.most_common():
    print(f"SKIP x{n} {key} [e.g. {example[key]}]")
print(f"seal: {sum(counts.values())} skipped tests across {len(counts)} reasons")
PY2
        tail -n 3 /tmp/seal-trial.log
        # twisted's PsycopgConnector (this commit) passes psycopg2-style `database=` to psycopg 3,
        # which rejects it, so its Psycopg* tests skip although PostgreSQL is up.
        python -c "
import psycopg
try:
    psycopg.connect(database='twisted_test', user='twisted_test', password='twisted_test').close()
    print('seal: twisted PsycopgConnector call accepted')
except psycopg.ProgrammingError as e:
    print('seal: twisted PsycopgConnector call rejected by psycopg', psycopg.__version__, '->', e)
"
        echo "=== seal skip report (twisted): why the remaining skips cannot run here ==="
        echo "SKIP twisted.test.test_adbapi Psycopg*: twisted bug at this commit, its PsycopgConnector passes database= which psycopg 3 rejects (shown above) although PostgreSQL is up; the MySQL and SQLite3 test_adbapi classes run"
        echo "SKIP twisted.test.test_adbapi Firebird*: kinterbasdb is a Python-2-only driver (no Python 3 release), so the Firebird connector cannot load"
        echo "SKIP twisted.test.test_adbapi PyPgSQL*: pyPgSQL is a Python-2-only driver (last release 2006), so the PyPgSQL connector cannot load"
        echo "SKIP twisted.test.test_adbapi pysqlite2*: pysqlite2 is the Python-2-only predecessor of the stdlib sqlite3 module; the SQLite3 connector tests run instead"
        echo "SKIP twisted.web.test.test_soap SOAPTests: SOAPpy is Python-2-only (last release 2011) and cannot be installed on Python 3"
        echo "SKIP 'not ported to Python 3' / 'Broken on Python 3.7+' / 'Broken by PEP 479': disabled in twisted's own source at this commit"
        echo "SKIP Windows/IOCP/win32events/CFReactor/kqueue/macOS tests: platform guards in twisted's own source (this leg is Linux)"
        echo "SKIP root-only (UID/GID change, shadow db) and tun/tap device tests: the GitHub runner user is not root and cannot configure network devices"
        echo "SKIP NPN/HTTP2/SSL-present/asyncio-present tests: they test the absence of a feature that is present here"
        echo "SKIP twisted.trial.test.test_skip: trial's own tests of the skip mechanism, skipped by design"
        ;;
    *)
        exit 1
        ;;
esac
