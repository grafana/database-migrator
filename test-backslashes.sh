#!/bin/bash
# Run against a disposable MySQL database named migrator_test.
set -euo pipefail
workdir=$(mktemp -d)
trap 'rm -rf "$workdir"' EXIT
sqlite3 "$workdir/source.db" <<'SQL'
CREATE TABLE records ("value\q" TEXT);
INSERT INTO records VALUES ('regex: ' || char(92) || char(92) || '.');
INSERT INTO records VALUES (char(92) || 'n');
INSERT INTO records VALUES ('path' || char(92) || 'q');
INSERT INTO records VALUES ('quote: '' and ' || char(92) || '"');
SQL
mysql "$@" migrator_test -e 'CREATE TABLE records (`value\q` TEXT)'
bash ./sqlitedump.sh "$workdir/source.db" > "$workdir/dump.sql"
mysql "$@" migrator_test < "$workdir/dump.sql"
sqlite3 "$workdir/source.db" 'SELECT hex("value\q") FROM records ORDER BY 1' > "$workdir/expected"
mysql "$@" -N migrator_test -e 'SELECT HEX(`value\q`) FROM records ORDER BY 1' > "$workdir/actual"
diff -u "$workdir/expected" "$workdir/actual"
