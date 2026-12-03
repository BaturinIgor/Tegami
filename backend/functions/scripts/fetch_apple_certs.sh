#!/bin/sh
# Downloads Apple's root certificates used to verify StoreKit 2 signed transactions (functions/certs, not committed).
set -e
cd "$(dirname "$0")/.."
mkdir -p certs
curl -fsSL -o certs/AppleRootCA-G3.cer https://www.apple.com/certificateauthority/AppleRootCA-G3.cer
curl -fsSL -o certs/AppleRootCA-G2.cer https://www.apple.com/certificateauthority/AppleRootCA-G2.cer
curl -fsSL -o certs/AppleIncRootCertificate.cer https://www.apple.com/appleca/AppleIncRootCertificate.cer
ls -l certs
