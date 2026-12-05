#!/usr/bin/env bash
set -euo pipefail

if (( $# != 1 )); then
  printf 'Usage: %s <IPv4-address>\n' "$0" >&2
  exit 2
fi

ROBOT_IP="$1"
octet='(25[0-5]|2[0-4][0-9]|1[0-9]{2}|[1-9]?[0-9])'
if [[ ! "$ROBOT_IP" =~ ^$octet\.$octet\.$octet\.$octet$ ]]; then
  printf 'Invalid IPv4 address: %s\n' "$ROBOT_IP" >&2
  exit 2
fi

SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
TLS_DIR="$SCRIPT_DIR/output"
cert_dir="$TLS_DIR/$ROBOT_IP"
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

if [[ -e "$cert_dir" || -L "$cert_dir" ]]; then
  printf 'Move the existing certificate directory before issuing again: %s\n' "$cert_dir" >&2
  exit 1
fi
mkdir "$staging_dir/$ROBOT_IP"
cd "$staging_dir/$ROBOT_IP"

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

openssl x509 -req -in robot.csr -CA "$TLS_DIR/root.crt" -CAkey "$TLS_DIR/root.key" \
  -CAcreateserial -days 365 -sha256 -extfile robot.ext -out robot.crt

openssl verify -CAfile "$TLS_DIR/root.crt" -purpose sslserver -verify_ip "$ROBOT_IP" robot.crt
mv "$staging_dir/$ROBOT_IP" "$TLS_DIR/"
printf 'Certificate and key saved in %s\n' "$cert_dir"
