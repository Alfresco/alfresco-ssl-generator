#! /bin/bash

function checkIfRecordExists {
  result=$(sed -n "/^$2.*$3/p" <<< "$1")
}

function validateKeystore {
  content=$(keytool -list -keystore $1 -storepass $2)

  checkIfRecordExists "$content" "Keystore type:" "$3"
  if [ -z "$result" ]; then
    echo "Invalid/Missing Keystore type $3"
    exit 1
  fi

  checkIfRecordExists "$content" "$4" "PrivateKeyEntry"
  if [ -z "$result" ]; then
    echo "Invalid/Missing Keystore private key $4"
    exit 1
  fi

  if [ -n "${5-}" ]; then
    checkIfRecordExists "$content" "$5" "trustedCertEntry"
    if [ -z "$result" ]; then
      echo "Invalid/Missing Keystore certificate $5"
      exit 1
    fi
  fi
}

function validateTruststore {
  content=$(keytool -list -keystore $1 -storepass $2)

  checkIfRecordExists "$content" "Keystore type:" "$3"
  if [ -z "$result" ]; then
    echo "Invalid/Missing Truststore type $3"
    exit 1
  fi

  checkIfRecordExists "$content" "$4" "trustedCertEntry"
  if [ -z "$result" ]; then
    echo "Invalid/Missing Keystore certificate $4"
    exit 1
  fi
}

function validateEncryption {
  content=$(keytool -list -keystore $1 -storepass $2)

  checkIfRecordExists "$content" "Keystore type:" "$3"
  if [ -z "$result" ]; then
    echo "Invalid/Missing Keystore type $3"
    exit 1
  fi

  checkIfRecordExists "$content" "$4" "SecretKeyEntry"
  if [ -z "$result" ]; then
    echo "Invalid/Missing Keystore private key $4"
    exit 1
  fi
}

function validateCertificate {
  content=$(keytool -list -v -keystore $1 -storepass $2)
  result=$(sed -n "/^$3/p" <<< "$content")
  if [ -z "$result" ]; then
    echo "Invalid/Missing certificate $3"
    exit 1
  fi
}

function checkSingleSANExists {
  dns_line="  DNSName: $2"
  result=$(sed -n "/^$dns_line/p" <<< "$1")
  if [ -z "$result" ]; then
    echo "Expected SAN not found $2"
    exit 1
  fi
}

function checkSingleSANDoesntExist {
  dns_line="  DNSName: $2"
  result=$(sed -n "/^$dns_line/p" <<< "$1")
  if [ -n "$result" ]; then
    echo "Not expected SAN found $2"
    exit 1
  fi
}

function validateSubjectAlternativeNames {
  content=$(keytool -list -v -keystore $1 -storepass $2)

  checkSingleSANExists "$content" $3
  if [ -n "${4-}" ]; then
    checkSingleSANExists "$content" $4
  fi
  if [ -n "${5-}" ]; then
    checkSingleSANExists "$content" $5
  fi
}

function validateSubjectAlternativeNamesNotFound {
  content=$(keytool -list -v -keystore $1 -storepass $2)

  checkSingleSANDoesntExist "$content" $3
  if [ -n "${4-}" ]; then
    checkSingleSANDoesntExist "$content" $4
  fi
  if [ -n "${5-}" ]; then
    checkSingleSANDoesntExist "$content" $5
  fi
}

# The first certificate of entry $3 (the key owner) must use key type $4 and signature algorithm $5
function validateKeyAndSignature {
  content=$(keytool -list -v -keystore $1 -storepass $2 -alias $3 | sed '/^Certificate\[2\]:/,$d')

  if ! grep -qF "Subject Public Key Algorithm: $4" <<< "$content"; then
    echo "Expected key type $4 for alias $3, found:"
    grep "Subject Public Key Algorithm:" <<< "$content" || true
    exit 1
  fi

  if ! grep -qF "Signature algorithm name: $5" <<< "$content"; then
    echo "Expected signature algorithm $5 for alias $3, found:"
    grep "Signature algorithm name:" <<< "$content" || true
    exit 1
  fi
}

# Certificate file $1 must expire in $2 days (one day of tolerance)
function validateValidityDays {
  if ! openssl x509 -checkend $(( ($2 - 1) * 86400 )) -noout -in $1 > /dev/null; then
    echo "Certificate $1 expires before $2 days"
    exit 1
  fi
  if openssl x509 -checkend $(( ($2 + 1) * 86400 )) -noout -in $1 > /dev/null; then
    echo "Certificate $1 is valid for more than $2 days"
    exit 1
  fi
}

# Properties file $1 must contain the line $2
function validatePropertyLine {
  if ! grep -qxF "$2" $1; then
    echo "Expected line $2 in $1"
    exit 1
  fi
}

# Private key file $1 (encrypted with optional password $2) must be ECDSA P-384 with a named curve,
# not explicit curve parameters
function validateNamedCurve {
  if ! openssl pkey -in $1 -passin pass:${2:-} -noout -text | grep -qF "ASN1 OID: secp384r1"; then
    echo "Expected a P-384 key with a named curve in $1"
    exit 1
  fi
}

# Generated passwords file $1 must be readable and writable by its owner only
function validateOwnerOnly {
  if [ -n "$(find $1 -perm -010 -o -perm -020 -o -perm -040 -o -perm -001 -o -perm -002 -o -perm -004)" ]; then
    echo "$1 must be readable by its owner only"
    exit 1
  fi
}

# The command after the description and the message must fail, and print the message
# The macOS Keychain imports PKCS12 files only with 3DES encryption and a SHA-1 MAC
function validateBrowserP12 {
  info=$(openssl pkcs12 -in "$1" -passin "pass:$2" -info -noout 2>&1)
  if ! echo "$info" | grep -q "^MAC: sha1" || echo "$info" | grep -q "PBES2"; then
    echo "$1 must use 3DES encryption and a SHA-1 MAC"
    exit 1
  fi
}

function expectFailureWithMessage {
  description=$1
  message=$2
  shift 2
  if output=$("$@" 2>&1); then
    echo "Expected failure: $description"
    exit 1
  fi
  if ! grep -qF "$message" <<< "$output"; then
    echo "Expected message \"$message\" for: $description, found:"
    echo "$output"
    exit 1
  fi
}

# The command after the description must fail
function expectFailure {
  description=$1
  shift
  if "$@" > /dev/null 2>&1; then
    echo "Expected failure: $description"
    exit 1
  fi
}
