#!/usr/bin/env bash
set -euo pipefail

ROBOT_IP=192.168.1.107
SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
TLS_DIR="$SCRIPT_DIR/output"
umask 077

if [[ ! -f "$TLS_DIR/root.crt" || ! -f "$TLS_DIR/root.key" ]]; then
  printf 'CA files are missing from %s. Run create_ca.sh first if you need a new CA.\n' "$TLS_DIR" >&2
  exit 1
fi

# One issuance at a time. Keep new files here until verification succeeds.
staging_dir="$TLS_DIR/.issue-cert"
mkdir -m 700 "$staging_dir"
trap 'rm -rf "$staging_dir"' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

for file in robot.key robot.csr robot.ext robot.crt; do
  if [[ -e "$TLS_DIR/$file" || -L "$TLS_DIR/$file" ]]; then
    printf 'Move the existing robot files out of %s before issuing again. Found %s.\n' "$TLS_DIR" "$file" >&2
    exit 1
  fi
done
cd "$staging_dir"

# Create the robot's key and have your root CA sign its certificate.
openssl genrsa -out robot.key 2048
openssl req -new -sha256 -key robot.key -subj "/CN=MasterPi" -out robot.csr

cat > robot.ext <<EOF
basicConstraints = critical,CA:FALSE
keyUsage = critical,digitalSignature,keyEncipherment
extendedKeyUsage = serverAuth
subjectAltName = IP:${ROBOT_IP}
subjectKeyIdentifier = hash
authorityKeyIdentifier = keyid,issuer
EOF

openssl x509 -req -in robot.csr -CA ../root.crt -CAkey ../root.key \
  -CAcreateserial -days 365 -sha256 -extfile robot.ext -out robot.crt

openssl verify -CAfile ../root.crt -purpose sslserver -verify_ip "$ROBOT_IP" robot.crt
mv robot.key robot.csr robot.ext robot.crt ..
