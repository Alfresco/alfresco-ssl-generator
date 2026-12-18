#! /bin/bash

set -o errexit
set -o pipefail
set -o nounset

# This script is a follow up to run_ca.sh script.
# It is responsible for sets of keystores and truststores for services to be used in mTLS approach.

# Load common functions and variables
SCRIPT_DIR="$(dirname "$(realpath "$0")")"
source $SCRIPT_DIR/utils.sh


# PARAMETERS

# Using "current" format by default (only available from ACS 7.0+)
ALFRESCO_FORMAT=current

# Service name, to be used as folder name where results are generated to
SERVICE_NAME=service
# Folder name to place results of script in
SUBFOLDER_NAME=
# Alias of private key
ALIAS=
# Role to be fulfilled by the keystore key (both/client/server)
ROLE="both"
# Distinguished name of the CA
SERVICE_CERT_DNAME="/C=GB/ST=UK/L=Maidenhead/O=Alfresco Software Ltd./OU=Unknown/CN=Custom Service"
# Service server name, to be used as Alternative Name in the certificates
SERVICE_SERVER_NAME=localhost
# Validity of the certificate in days
VALIDITY_DURATION=730

# Root CA Password
ROOT_CA_PASS=
# Key algorithm for new keys: ec (ECDSA P-384) or rsa.
# When empty: ec, or rsa when KEY_SIZE is set
KEY_ALG=
# RSA key length (3072, 4096), at least 3072, by default 3072. Used only for RSA keys
KEY_SIZE=
# Keystore format (PKCS12, JKS, JCEKS)
KEYSTORE_TYPE=JCEKS
# Default password for keystore and private key
KEYSTORE_PASS=$PASSWORD_PLACEHOLDER

NO_TRUSTSTORE=false
# Truststore format (JKS, JCEKS)
TRUSTSTORE_TYPE=JCEKS
# Default password for truststore
TRUSTSTORE_PASS=$PASSWORD_PLACEHOLDER

function readKeystorePassword {
  PASSWORD=$KEYSTORE_PASS
  askForPasswordIfNeeded "[service name] $SERVICE_NAME, [role] $ROLE, keystore"
  KEYSTORE_PASS=$PASSWORD
}

function readTruststorePassword {
  PASSWORD=$TRUSTSTORE_PASS
  askForPasswordIfNeeded "[service name] $SERVICE_NAME, [role] $ROLE, truststore"
  TRUSTSTORE_PASS=$PASSWORD
}

# Set basic settings depending on role
function settingsBasedOnRole {
  if [ "$ROLE" == "client" ]; then
    EXTENSION=client_cert
    FILE_SUFFIX=_client
    echo "Warning: For client role, servername parameter will be unused even if provided."
    SERVICE_SERVER_NAME=
  elif [ "$ROLE" == "server" ]; then
    EXTENSION=server_cert
    FILE_SUFFIX=_server
  elif [ "$ROLE" == "both" ]; then
    EXTENSION=clientServer_cert
    FILE_SUFFIX=
  elif [ -z "$ROLE" ]; then
    echo "Warning: No role provided, using default role: 'both'"
    ROLE="both"
    EXTENSION=clientServer_cert
    FILE_SUFFIX=
  else
    echo "Unsupported role provided $ROLE, valid roles are client/server/both"
    exit 1
  fi
}

# Generates service keystore, trustore and certificate required for Alfresco SSL configuration
function generate {
  echo "---Run Additional Script Execution for $SERVICE_NAME---"

  if ! [[ "$VALIDITY_DURATION" =~ ^[0-9]+$ ]] || [ $VALIDITY_DURATION -lt 1 ]; then
    echo "Validity of the certificate must be at least 1 day"
    exit 1
  fi

  if [ -z "$ROOT_CA_PASS" ]; then
    echo "Root CA password [parameter: rootcapass] is mandatory"
    exit 1
  fi

  if [ -z "$ALIAS" ]; then
    ALIAS=$SERVICE_NAME
  fi

  if [ -z "$SUBFOLDER_NAME" ]; then
    SUBFOLDER_NAME=$SERVICE_NAME
  fi

  settingsBasedOnRole

  readKeystorePassword
  if [ "$NO_TRUSTSTORE" = "false" ]; then
    readTruststorePassword
  fi

  SERVICE_KEYSTORES_DIR=$KEYSTORES_DIR/$SUBFOLDER_NAME
  if [ ! -d "$SERVICE_KEYSTORES_DIR" ]; then
    mkdir -p $SERVICE_KEYSTORES_DIR
  fi

  if [ "$ROLE" != "client" ]; then
    subjectAlternativeNames $SERVICE_SERVER_NAME
  fi

  FILE_NAME=$SERVICE_NAME$FILE_SUFFIX

  #Generate key and CSR
  openssl req "${NEW_KEY_ARGS[@]}" -nodes -out $CERTIFICATES_DIR/$FILE_NAME.csr -keyout $CERTIFICATES_DIR/$FILE_NAME.key -subj "$SERVICE_CERT_DNAME"

  #Sign CSR with CA
  warnIfCertificateOutlivesCa $VALIDITY_DURATION $CA_DIR/certs/ca.cert.pem
  openssl ca -config $SCRIPT_DIR/openssl.cnf -extensions $(certExtension $EXTENSION) -days $VALIDITY_DURATION -passin "pass:$ROOT_CA_PASS" -batch -notext \
  -in $CERTIFICATES_DIR/$FILE_NAME.csr -out $CERTIFICATES_DIR/$FILE_NAME.cer

  #Export keystore with key and certificate
  openssl pkcs12 -export -out $CERTIFICATES_DIR/$FILE_NAME.p12 -inkey $CERTIFICATES_DIR/$FILE_NAME.key \
  -in $CERTIFICATES_DIR/$FILE_NAME.cer -password "pass:$KEYSTORE_PASS" -certfile $CA_DIR/certs/ca.cert.pem

  #Convert keystore to desired format, set alias
  keytool -importkeystore \
  -srckeystore $CERTIFICATES_DIR/$FILE_NAME.p12 -destkeystore ${SERVICE_KEYSTORES_DIR}/$FILE_NAME.keystore \
  -srcstoretype PKCS12 -deststoretype $KEYSTORE_TYPE \
  -srcstorepass "$KEYSTORE_PASS" -deststorepass "$KEYSTORE_PASS" \
  -srcalias 1 -destalias $ALIAS \
  -srckeypass "$KEYSTORE_PASS" -destkeypass "$KEYSTORE_PASS" \
  -noprompt

  # A PKCS12 client keystore can be imported into a browser. The macOS Keychain imports PKCS12 files
  # only with 3DES encryption and a SHA-1 MAC, so a copy in that format is written next to the keystore.
  if [ "$ROLE" == "client" ] && [ "$(echo "$KEYSTORE_TYPE" | tr '[:lower:]' '[:upper:]')" == "PKCS12" ]; then
    openssl pkcs12 -export -out ${SERVICE_KEYSTORES_DIR}/$FILE_NAME.p12 -inkey $CERTIFICATES_DIR/$FILE_NAME.key \
    -in $CERTIFICATES_DIR/$FILE_NAME.cer -password "pass:$KEYSTORE_PASS" -certfile $CA_DIR/certs/ca.cert.pem \
    -name $ALIAS -keypbe PBE-SHA1-3DES -certpbe PBE-SHA1-3DES -macalg sha1
  fi

  #Import CA certificate into Service keystore, for complete certificate chain
  keytool -importcert -noprompt -alias ssl.alfresco.ca -file $CA_DIR/certs/ca.cert.pem \
  -keystore ${SERVICE_KEYSTORES_DIR}/$FILE_NAME.keystore -storetype $KEYSTORE_TYPE -storepass "$KEYSTORE_PASS"

  # Create Keystore password file
  echo "keystore.password=$KEYSTORE_PASS" >> ${SERVICE_KEYSTORES_DIR}/$FILE_NAME-keystore-passwords.properties
  echo "aliases=$ALIAS" >> ${SERVICE_KEYSTORES_DIR}/$FILE_NAME-keystore-passwords.properties
  echo "$ALIAS.password=$KEYSTORE_PASS" >> ${SERVICE_KEYSTORES_DIR}/$FILE_NAME-keystore-passwords.properties

  if [ "$NO_TRUSTSTORE" = "false" ]; then
    # Include CA certificates in Service Truststore
    keytool -import -trustcacerts -noprompt -alias alfresco.ca -file $CA_DIR/certs/ca.cert.pem \
    -keystore ${SERVICE_KEYSTORES_DIR}/$FILE_NAME.truststore -storetype $TRUSTSTORE_TYPE -storepass "$TRUSTSTORE_PASS"

    # Create TrustStore password file
    echo "keystore.password=$TRUSTSTORE_PASS" >> ${SERVICE_KEYSTORES_DIR}/$FILE_NAME-truststore-passwords.properties
    echo "aliases=alfresco.ca" >> ${SERVICE_KEYSTORES_DIR}/$FILE_NAME-truststore-passwords.properties
  fi

  #
  # Removing files for current Alfresco Format
  #
  if [ "$ALFRESCO_FORMAT" = "current" ]; then
    rm ${SERVICE_KEYSTORES_DIR}/$FILE_NAME-keystore-passwords.properties
    if [ "$NO_TRUSTSTORE" = "false" ]; then
      rm ${SERVICE_KEYSTORES_DIR}/$FILE_NAME-truststore-passwords.properties
    fi
  fi
}

# EXECUTION
# Parse params from command line
while test $# -gt 0
do
    case "$1" in
        # Service name
        -servicename)
            SERVICE_NAME=$2
            shift
        ;;
        # Subfolder name, useful multiple keystores per service, if unset will take on -servicename value
        -subfoldername)
            SUBFOLDER_NAME=$2
            shift
        ;;
        # Private Key alias
        -alias)
            ALIAS=$2
            shift
        ;;
        # Role: server, client, both (default)
        -role)
            ROLE=$2
            shift
        ;;
        # Root CA password
        -rootcapass)
            ROOT_CA_PASS=$2
            shift
        ;;
        # ec (ECDSA P-384, default) or rsa
        -keyalg)
            KEY_ALG=$2
            shift
        ;;
        # 3072, 4096, ... (RSA only; without -keyalg it selects RSA)
        -keysize)
            KEY_SIZE=$2
            shift
        ;;
        # PKCS12, JKS, JCEKS
        -keystoretype)
            KEYSTORE_TYPE=$2
            shift
        ;;
        # Password for keystore and private key
        -keystorepass)
            KEYSTORE_PASS=$2
            shift
        ;;
        # Flag blocking generating of a truststore
        -notruststore)
            NO_TRUSTSTORE=true
        ;;
        # JKS, JCEKS
        -truststoretype)
            TRUSTSTORE_TYPE=$2
            shift
        ;;
        # Password for truststore
        -truststorepass)
            TRUSTSTORE_PASS=$2
            shift
        ;;
        # DName for Service certificate
        -certdname)
            SERVICE_CERT_DNAME="$2"
            shift
        ;;
        # Validity of the certificate in days
        -validityduration)
            VALIDITY_DURATION="$2"
            shift
        ;;
        # DNS name for Service
        -servername)
            SERVICE_SERVER_NAME="$2"
            shift
        ;;
        # Alfresco Format: "classic" / "current" is supported only from 7.0
        -alfrescoformat)
            ALFRESCO_FORMAT="$2"
            shift
        ;;
        *)
            echo "An invalid parameter was received: $1"
            echo "Allowed parameters:"
            echo "  -servicename"
            echo "  -subfoldername"
            echo "  -alias"
            echo "  -role"
            echo "  -rootcapass"
            echo "  -keyalg"
            echo "  -keysize"
            echo "  -keystoretype"
            echo "  -keystorepass"
            echo "  -notruststore"
            echo "  -truststoretype"
            echo "  -truststorepass"
            echo "  -certdname"
            echo "  -validityduration"
            echo "  -servername"
            echo "  -alfrescoformat"
            exit 1
        ;;
    esac
    shift
done

checkKeyAlgorithm
generate
