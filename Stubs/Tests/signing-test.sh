#!/bin/bash
# Makes a fake Apple chain, signs with Stubs' code, and verifies with OpenSSL.
set -euo pipefail
OSSL=$(brew --prefix openssl@3)/bin/openssl
T=$(mktemp -d)
cd "$T"
$OSSL req -x509 -newkey rsa:2048 -nodes -keyout root.key -out root.pem -days 30 -subj "/CN=Test Root" 2>/dev/null
$OSSL req -newkey rsa:2048 -nodes -keyout int.key -out int.csr -subj "/CN=Apple Worldwide Developer Relations Certification Authority/OU=G4/O=Apple Inc./C=US" 2>/dev/null
printf "basicConstraints=critical,CA:true\nkeyUsage=critical,keyCertSign,cRLSign\n" > ca.ext
$OSSL x509 -req -in int.csr -CA root.pem -CAkey root.key -CAcreateserial -out int.pem -days 30 -extfile ca.ext 2>/dev/null
$OSSL req -newkey rsa:2048 -nodes -keyout leaf.key -out leaf.csr -subj "/UID=pass.com.test.stubs/CN=Pass Type ID: pass.com.test.stubs/OU=ABCDE12345/O=Test/C=IN" 2>/dev/null
$OSSL x509 -req -in leaf.csr -CA int.pem -CAkey int.key -CAcreateserial -out leaf.pem -days 30 2>/dev/null
$OSSL req -newkey rsa:2048 -nodes -keyout app.key -out app.csr -subj "/UID=ABCDE12345/CN=Apple Distribution: Someone (ABCDE12345)/OU=ABCDE12345/O=Someone/C=IN" 2>/dev/null
$OSSL x509 -req -in app.csr -CA int.pem -CAkey int.key -CAcreateserial -out app.pem -days 30 2>/dev/null
for n in leaf int app; do $OSSL x509 -in $n.pem -outform DER -out $n.der; done
$OSSL rsa -in leaf.key -traditional -outform DER -out leaf.key.der 2>/dev/null

"$1" "$T"

$OSSL smime -verify -binary -inform DER -in signature -content manifest.json -CAfile root.pem -purpose any -out /dev/null
echo "ok: CMS signature verifies with OpenSSL"
$OSSL cms -cmsout -print -inform DER -in signature | grep -E "signingTime|messageDigest|contentType|sha256" | head -8
$OSSL req -in request.pem -verify -noout
echo "ok: CSR verifies"
unzip -t test.zip
echo "ok: ZIP is valid"
