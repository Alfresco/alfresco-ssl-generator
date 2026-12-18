SCRIPT_DIR="$(dirname "$(realpath "$0")")"

# DIRECTORIES
CA_DIR=ca
KEYSTORES_DIR=keystores
CERTIFICATES_DIR=certificates

# Succeeds when the folder has files or folders whose names do not start with a dot.
# Hidden files such as .DS_Store or .gitkeep do not count as generated stores.
function hasVisibleFiles {
  [ -n "$(find "$1" -mindepth 1 -maxdepth 1 ! -name '.*' -print 2>/dev/null | head -n 1)" ]
}

# KEY ALGORITHM
# Smallest RSA modulus accepted for new keys.
MIN_RSA_KEY_SIZE=3072

function checkRsaKeySize {
  if ! [[ "$1" =~ ^[0-9]+$ ]] || [ "$1" -lt $MIN_RSA_KEY_SIZE ]; then
    echo "RSA key size must be a number of at least $MIN_RSA_KEY_SIZE bits, received: $1"
    echo "Use -keyalg ec for ECDSA P-384 keys, or -keysize $MIN_RSA_KEY_SIZE or more for RSA keys."
    exit 1
  fi
}

# Accepted values for -keyalg, in any case: ec (ECDSA P-384) or rsa (RSA with -keysize bits).
# Without -keyalg, the key is ECDSA P-384, or RSA when -keysize is given.
# Callers leave KEY_ALG and KEY_SIZE empty when the parameters are not given.
# Sets NEW_KEY_ARGS, the array of "openssl req" arguments to create a new private key.
function checkKeyAlgorithm {
  if [ -z "$KEY_ALG" ]; then
    if [ -n "$KEY_SIZE" ]; then
      KEY_ALG=rsa
    else
      KEY_ALG=ec
    fi
  fi
  KEY_ALG=$(echo "$KEY_ALG" | tr '[:upper:]' '[:lower:]')
  case "$KEY_ALG" in
    ec)
      if [ -n "$KEY_SIZE" ]; then
        echo "Warning: -keysize $KEY_SIZE is ignored, ECDSA keys always use the P-384 curve."
      fi
      createEcParameters
      NEW_KEY_ARGS=(-newkey "ec:$EC_PARAM_FILE")
    ;;
    rsa)
      KEY_SIZE=${KEY_SIZE:-$MIN_RSA_KEY_SIZE}
      checkRsaKeySize $KEY_SIZE
      NEW_KEY_ARGS=(-newkey "rsa:$KEY_SIZE")
    ;;
    *)
      echo "Unsupported key algorithm $KEY_ALG, valid values are ec/rsa"
      exit 1
    ;;
  esac
}

# Writes the P-384 curve parameters to a temporary file EC_PARAM_FILE, removed when the script exits.
# EC keys are created from this file. It names the curve (named_curve), because Java does not accept
# explicit curve parameters, which OpenSSL 1.0.x writes by default. OpenSSL 1.0.x does not support
# the "-pkeyopt ec_param_enc" option, so the parameters are created with "openssl ecparam".
function createEcParameters {
  EC_PARAM_FILE=$(mktemp)
  trap 'rm -f "$EC_PARAM_FILE"' EXIT
  openssl ecparam -name secp384r1 -param_enc named_curve -out "$EC_PARAM_FILE"
}

# Creates the CA private key in file $1, encrypted with AES-256 and password $2
function generateCaKey {
  if [ "$KEY_ALG" == "ec" ]; then
    openssl genpkey -paramfile "$EC_PARAM_FILE" -aes256 -pass "pass:$2" -out $1
  else
    openssl genrsa -aes256 -passout "pass:$2" -out $1 $KEY_SIZE
  fi
}

# Name of the openssl.cnf extension section for certificate type $1.
# EC keys get the "_ec" variant, which has no keyEncipherment key usage.
function certExtension {
  if [ "$KEY_ALG" == "ec" ]; then
    echo "${1}_ec"
  else
    echo "$1"
  fi
}

# Warns when a certificate valid for $1 days would outlive the CA certificate $2
function warnIfCertificateOutlivesCa {
  if ! openssl x509 -noout -in $2 > /dev/null 2>&1; then
    echo "Warning: cannot read the CA certificate $2, so its expiry date is not checked."
    return
  fi
  if ! openssl x509 -checkend $(( $1 * 86400 )) -noout -in $2 > /dev/null; then
    echo "Warning: the certificate is valid for $1 days, but the CA certificate $2 expires earlier."
    echo "Clients stop trusting the certificate when the CA certificate expires."
  fi
}

# METADATA ENCRYPTION KEY
# Sets ENC_KEY_ALG, the keytool arguments for the metadata encryption key.
# ENC_KEY_ALGORITHM is AES (AES-256) or DESede, in any case. When empty, it follows the Repository default of
# format $1: AES for "current" (ACS 7.0+), DESede for "classic" (older ACS versions).
function resolveEncryptionKeyAlgorithm {
  if [ -z "$ENC_KEY_ALGORITHM" ]; then
    if [ "$1" == "current" ]; then
      ENC_KEY_ALGORITHM=AES
    else
      ENC_KEY_ALGORITHM=DESede
    fi
  fi
  case $(echo "$ENC_KEY_ALGORITHM" | tr '[:upper:]' '[:lower:]') in
    aes) ENC_KEY_ALGORITHM=AES ;;
    desede) ENC_KEY_ALGORITHM=DESede ;;
  esac
  if [ "$ENC_KEY_ALGORITHM" == "AES" ]; then
    ENC_KEY_ALG="-keyalg AES -keysize 256"
  elif [ "$ENC_KEY_ALGORITHM" == "DESede" ]; then
    echo "Warning: DESede (Triple DES) is deprecated. Use it only for ACS versions before 7.0, or to match the metadata encryption key of an existing installation."
    echo "For an AES-256 key use -enckeyalg AES, and set encryption.keyAlgorithm=AES and encryption.cipherAlgorithm=AES/CBC/PKCS5Padding in the Repository."
    ENC_KEY_ALG="-keyalg DESede"
  else
    echo "Unsupported encryption key algorithm $ENC_KEY_ALGORITHM, valid values are AES/DESede"
    exit 1
  fi
}

# PASSWORD RELATED
PASSWORD_PLACEHOLDER="password_placeholder"

function verifyPasswordConditions {
  CHECK_FAILED=false

  PASSWORD_LENGTH=${#PASSWORD}
  if [ $PASSWORD_LENGTH -lt 6 ] || [ $PASSWORD_LENGTH -gt 1023 ]
  then
    printf "\nPassword must have at least 6 characters and no more than 1023\n"
    CHECK_FAILED=true
  fi
}

function readPassword {
  read -s -r -p "Please enter password for $1 (leading and trailing spaces will be removed): " PASSWORD

  verifyPasswordConditions
  if $CHECK_FAILED; then
    PASSWORD=$PASSWORD_PLACEHOLDER
    return
  fi

  read -s -r -p $'\nPlease repeat pass phrase : ' PASSWORD_CHECK

  if [ "$PASSWORD" != "$PASSWORD_CHECK" ]
  then
    echo
    echo "Password verification failed"
    PASSWORD=$PASSWORD_PLACEHOLDER
    return
  fi
}

function askForPasswordIfNeeded {
  if [ "$PASSWORD" != "$PASSWORD_PLACEHOLDER" ]; then
    verifyPasswordConditions
    if $CHECK_FAILED; then
      exit 1
    fi
  fi

  while [ "$PASSWORD" == "$PASSWORD_PLACEHOLDER" ]
  do
    readPassword "$1"
  done

  echo
}

# SUBJECT ALTERNATIVE NAME
function subjectAlternativeNames {
  #Subject Alternative Name provided through config file substitution
  if [ -n "$1" ]; then
    #Clear existing DNS.X lines in openssl.cnf file
    if [[ "$OSTYPE" == "darwin"* ]]; then
      sed -i '' '/^DNS./d' $SCRIPT_DIR/openssl.cnf
    else
      sed -i '/^DNS./d' $SCRIPT_DIR/openssl.cnf
    fi

    SED_HOSTNAMES=
    COUNTER=0
    #Split given server names by "," separator
    #Create a string that would place every hostname as a separate DNS.{counter} = {hostname} line
    IFS=',' read -ra HOSTNAMES <<< "$1"
    for HOSTNAME in "${HOSTNAMES[@]}"; do
      COUNTER=$((COUNTER + 1))
      SED_HOSTNAMES="$SED_HOSTNAMES\\
DNS.$COUNTER = $HOSTNAME"
    done

    #Place that string in openssl.cnf file under [alt_names]
    if [[ "$OSTYPE" == "darwin"* ]]; then
      sed -i '' "/\[alt_names\]/ {a${SED_HOSTNAMES}
}" $SCRIPT_DIR/openssl.cnf
    else
      sed -i "/\[alt_names\]/ {a${SED_HOSTNAMES}
}" $SCRIPT_DIR/openssl.cnf
    fi
  fi
}