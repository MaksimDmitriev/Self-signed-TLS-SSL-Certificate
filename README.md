# Local TLS certificate authority

These scripts create a self-signed local certificate authority (CA) and use it to sign HTTPS server certificates for your robots and other local projects. They require Bash and OpenSSL with support for `openssl verify -verify_ip`. Both scripts store their files in `output/` next to the scripts, regardless of the directory you run them from.

## Create the CA

From the repository directory, run this once for a new CA.

```bash
./create_ca.sh
```

The script creates `output/`, generates the encrypted CA private key (`root.key`), and creates the self-signed CA certificate (`root.crt`). OpenSSL prompts you to set the key passphrase and enter it again when it creates the certificate. Keep the passphrase and key secure so you can use the same CA for future certificates.

If you already have a CA in `~/masterpi-tls` from the original script, create `output/` with mode `700` and copy your existing `root.key` and `root.crt` into it with `cp -p` to preserve their permissions. Copy `root.srl` too if present. Then proceed directly to issuance so clients that already trust your CA can keep using it.

## Issue a server certificate

```bash
./issue_cert.sh 192.168.1.107
```

Pass the IPv4 address clients use to reach the robot. The script generates a new private key (`robot.key`), signs a one-year HTTPS server certificate (`robot.crt`) with the existing CA, and verifies it against that CA and the supplied IP. Enter the CA key passphrase when prompted. This example saves both files under `output/192.168.1.107/`. Run the command with each additional robot's IP to issue a separate certificate with the same CA.

Configure the robot's HTTPS server with `robot.crt` and `robot.key` from its IP directory. Configure the client to trust `output/root.crt`. Keep `output/root.key` on the CA machine and restrict access to `robot.key` on the robot. To issue a replacement for the same IP, move that IP's directory to a private location, then run the command again with the same IP.

## GitHub

The scripts, this README, and `.gitignore` can be published. The scripts generate the keys on your machine, and Git ignores `output/`. Keep generated files and key passphrases out of commits, including any backups stored elsewhere.
