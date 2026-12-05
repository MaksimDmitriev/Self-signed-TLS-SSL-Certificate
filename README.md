# MasterPi local TLS certificates

These scripts create a local certificate authority (CA) and use it to sign an HTTPS server certificate for a MasterPi robot. They require Bash and OpenSSL with support for `openssl verify -verify_ip`. Both scripts store their files in `output/` next to the scripts, regardless of the directory you run them from.

## Create the CA

From the repository directory, run this once for a new CA.

```bash
./create_ca.sh
```

The script creates `output/`, generates the encrypted CA private key (`root.key`), and creates the self-signed CA certificate (`root.crt`). OpenSSL prompts you to set the key passphrase and enter it again when it creates the certificate. Keep the passphrase and key secure so you can use the same CA for future certificates.

If you already have a CA in `~/masterpi-tls` from the original script, create `output/` with mode `700` and copy your existing `root.key` and `root.crt` into it with `cp -p` to preserve their permissions. Copy `root.srl` too if present. Then proceed directly to issuance so clients that already trust your CA can keep using it.

## Issue the robot certificate

```bash
./issue_cert.sh
```

The script generates a new robot private key (`robot.key`) and signs a one-year server certificate (`robot.crt`) with the existing CA. Enter the CA key passphrase when prompted. The script verifies the certificate against `root.crt` for HTTPS server use at `192.168.1.107`. If the robot's reserved IP changes, update `ROBOT_IP` in `issue_cert.sh` before issuing a new certificate.

Configure the robot's HTTPS server with `robot.crt` and `robot.key`. Configure the client to trust `root.crt`. Keep `root.key` on the CA machine and restrict access to `robot.key` on the robot. To issue a replacement, move `robot.key`, `robot.crt`, `robot.csr`, and `robot.ext` out of `output/` to a private location, then run `./issue_cert.sh` again with the same CA.

## GitHub

The scripts, this README, and `.gitignore` can be published. The scripts contain the robot's local IP address and generate the keys on your machine. Git ignores `output/`. Keep generated files and key passphrases out of commits, including any backups stored elsewhere.
