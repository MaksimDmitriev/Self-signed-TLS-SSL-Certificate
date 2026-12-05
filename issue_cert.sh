ROBOT_IP=192.168.1.107
mkdir -m 700 "$HOME/masterpi-tls"
cd "$HOME/masterpi-tls"
umask 077

# Create your local root CA.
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
  -config root.cnf -out root.crt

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

openssl x509 -req -in robot.csr -CA root.crt -CAkey root.key \
  -CAcreateserial -days 365 -sha256 -extfile robot.ext -out robot.crt

openssl verify -CAfile root.crt -purpose sslserver -verify_ip "$ROBOT_IP" robot.crt