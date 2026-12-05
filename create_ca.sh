#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
TLS_DIR="$SCRIPT_DIR/output"
umask 077

if ! mkdir -m 700 "$TLS_DIR"; then
  printf 'Could not create %s. If it contains your CA, run issue_cert.sh to use it.\n' "$TLS_DIR" >&2
  exit 1
fi

# Remove an unfinished CA so creation can be retried after a failure.
trap 'rm -f "$TLS_DIR/root.cnf" "$TLS_DIR/root.key" "$TLS_DIR/root.crt.tmp"; rmdir "$TLS_DIR"' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
cd "$TLS_DIR"

cat > root.cnf <<'EOF'
[req]
distinguished_name = dn
x509_extensions = ca_extensions
prompt = no

[dn]
CN = MasterPi Local Root CA

[ca_extensions]
basicConstraints = critical,CA:TRUE,pathlen:0
keyUsage = critical,keyCertSign,cRLSign
subjectKeyIdentifier = hash
EOF

openssl genrsa -aes256 -out root.key 3072
openssl req -new -x509 -key root.key -sha256 -days 3650 \
  -config root.cnf -out root.crt.tmp
mv root.crt.tmp root.crt

trap - EXIT
