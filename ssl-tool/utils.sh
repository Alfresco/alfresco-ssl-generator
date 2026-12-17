SCRIPT_DIR="$(dirname "$(realpath "$0")")"

# DIRECTORIES
CA_DIR=ca
KEYSTORES_DIR=keystores
CERTIFICATES_DIR=certificates

# KEY ALGORITHM
# Smallest RSA modulus accepted for new keys. RSA 2048 is no longer a safe default.
MIN_RSA_KEY_SIZE=3072

function checkRsaKeySize {
  if ! [[ "$1" =~ ^[0-9]+$ ]] || [ "$1" -lt $MIN_RSA_KEY_SIZE ]; then
    echo "RSA key size must be a number of at least $MIN_RSA_KEY_SIZE bits, received: $1"
    exit 1
  fi
}

# Accepted values for -keyalg: ec (ECDSA P-384) or rsa (RSA with -keysize bits)
function checkKeyAlgorithm {
  case "$KEY_ALG" in
    ec)
    ;;
    rsa)
      checkRsaKeySize $KEY_SIZE
    ;;
    *)
      echo "Unsupported key algorithm $KEY_ALG, valid values are ec/rsa"
      exit 1
    ;;
  esac
}

# Arguments for "openssl req" to create a new private key
function newKeyArgs {
  if [ "$KEY_ALG" == "ec" ]; then
    echo "-newkey ec -pkeyopt ec_paramgen_curve:P-384"
  else
    echo "-newkey rsa:$KEY_SIZE"
  fi
}

# Creates the CA private key in file $1, encrypted with AES-256 and password $2
function generateCaKey {
  if [ "$KEY_ALG" == "ec" ]; then
    openssl genpkey -algorithm EC -pkeyopt ec_paramgen_curve:P-384 -aes256 -pass pass:$2 -out $1
  else
    openssl genrsa -aes256 -passout pass:$2 -out $1 $KEY_SIZE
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
  if ! openssl x509 -checkend $(( $1 * 86400 )) -noout -in $2 > /dev/null; then
    echo "Warning: the certificate is valid for $1 days, but the CA certificate $2 expires earlier."
    echo "Clients stop trusting the certificate when the CA certificate expires."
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