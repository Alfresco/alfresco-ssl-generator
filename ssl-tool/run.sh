#! /bin/bash

set -o errexit
set -o pipefail
set -o nounset

# This script generates certificates for Repository and SOLR TLS/SSL Mutual Auth Communication:
#
# * CA Entity to issue all required certificates (alias alfresco.ca)
# * Server Certificate for Alfresco (alias ssl.repo)
# * Server Certificate for SOLR (alias ssl.repo.client)
#
# "openssl.cnf" file is provided for CA Configuration.
#
# Once this script has been executed successfully, following resources are generated in ${KEYSTORES_DIR} folder for "classic" Alfresco format:
#
# .
# ├── alfresco
# │   ├── keystore
# │   ├── keystore-passwords.properties
# │   ├── ssl-keystore-passwords.properties
# │   ├── ssl-truststore-passwords.properties
# │   ├── ssl.keystore
# │   └── ssl.truststore
# ├── client
# │   └── browser.p12
# ├── solr
# │   ├── ssl-keystore-passwords.properties
# │   ├── ssl-truststore-passwords.properties
# │   ├── ssl.repo.client.keystore
# │   └── ssl.repo.client.truststore
# └── zeppelin
#     ├── ssl.repo.client.keystore
#     └── ssl.repo.client.truststore
#
# When using "current" Alfresco format (available from ACS 7.0), following resources are generated in ${KEYSTORES_DIR}
# .
# ├── alfresco
# │   ├── keystore
# │   ├── ssl.keystore
# │   └── ssl.truststore
# ├── client
# │   └── browser.p12
# ├── solr
# │   ├── ssl-repo-client.keystore
# │   └── ssl-repo-client.truststore
# └── zeppelin
#     ├── ssl-repo-client.keystore
#     └── ssl-repo-client.truststore
#
# "alfresco" files must be copied to "alfresco/keystore" folder
# "solr" files must be copied to "solr6/keystore"
# "zeppelin" files must be copied to "zeppelin/keystore"
# "client" files can be used from a browser to access the server using HTTPS in port 8443

# Load common functions and variables
SCRIPT_DIR="$(dirname "$(realpath "$0")")"
source $SCRIPT_DIR/utils.sh

# PARAMETERS

# Version of Alfresco: enterprise, community
ALFRESCO_VERSION=enterprise

# Using "current" format by default (only available from ACS 7.0+)
ALFRESCO_FORMAT=current

# Distinguished name of the CA
CA_DNAME="/C=GB/ST=UK/L=Maidenhead/O=Alfresco Software Ltd./OU=Unknown/CN=Custom Alfresco CA"
# Distinguished name of the Server Certificate for Alfresco
REPO_CERT_DNAME="/C=GB/ST=UK/L=Maidenhead/O=Alfresco Software Ltd./OU=Unknown/CN=Custom Alfresco Repository"
# Distinguished name of the Server Certificate for SOLR
SOLR_CLIENT_CERT_DNAME="/C=GB/ST=UK/L=Maidenhead/O=Alfresco Software Ltd./OU=Unknown/CN=Custom Alfresco Repository Client"
# Distinguished name of the Browser Certificate for SOLR
BROWSER_CLIENT_CERT_DNAME="/C=GB/ST=UK/L=Maidenhead/O=Alfresco Software Ltd./OU=Unknown/CN=Custom Browser Client"

# Alfresco and SOLR server names, to be used as Alternative Name in the certificates
CA_SERVER_NAME=localhost
ALFRESCO_SERVER_NAME=localhost
SOLR_SERVER_NAME=localhost

# Key algorithm for new keys: ec (ECDSA P-384) or rsa.
# When empty: ec, or rsa when KEY_SIZE is set
KEY_ALG=
# RSA key length (3072, 4096), at least 3072, by default 3072. Used only for RSA keys
KEY_SIZE=

# Keystore format (PKCS12, JKS, JCEKS)
KEYSTORE_TYPE=JCEKS
# Truststore format (JKS, JCEKS)
TRUSTSTORE_TYPE=JCEKS

# Password for every keystore and private key. A random one is generated when not set
KEYSTORE_PASS=
# Password for every truststore. A random one is generated when not set
TRUSTSTORE_PASS=
# Encryption secret key passwords. Random ones are generated when not set
ENC_STORE_PASS=
ENC_METADATA_PASS=
# File that receives the generated passwords
GENERATED_PASSWORDS_FILE=passwords.properties
GENERATED_PASSWORDS=

# Metadata encryption key algorithm: AES (AES-256) or DESede.
# When empty: AES for "current" format, DESede for "classic" format
ENC_KEY_ALGORITHM=

# Folder where keystores, truststores and cerfiticates are generated
KEYSTORES_DIR=keystores
ALFRESCO_KEYSTORES_DIR=keystores/alfresco
SOLR_KEYSTORES_DIR=keystores/solr
ZEPPELIN_KEYSTORES_DIR=keystores/zeppelin
CLIENT_KEYSTORES_DIR=keystores/client
CERTIFICATES_DIR=certificates

# Root CA validity in days (5 years)
CA_VALIDITY_DURATION=1825
# Validity of the certificates in days
CERT_VALIDITY_DURATION=730

# SCRIPT
# Generates every keystore, trustore and certificate required for Alfresco SSL configuration
function generate {

  # Encryption keystore format: PKCS12 (default for "current"), JCEKS (default for "classic")
  if [ "$ALFRESCO_FORMAT" == "current" ]; then
    ENC_STORE_TYPE=PKCS12
  else
    ENC_STORE_TYPE=JCEKS
  fi

  # Key algorithm: AES-256 for "current", DESede for "classic", unless -enckeyalg is given
  resolveEncryptionKeyAlgorithm $ALFRESCO_FORMAT

  # If target folder for Keystores is not empty, skip generation
  if hasVisibleFiles $KEYSTORES_DIR; then
    echo "Keystores folder is not empty, skipping generation process..."
    exit 1
  fi

  # Remove previous working directories and certificates
  if [ -d ca ]; then
      rm -rf ca/*
  fi

  # Create folders for truststores, keystores and certificates
  if [ ! -d "$KEYSTORES_DIR" ]; then
    mkdir -p $KEYSTORES_DIR
  else
    rm -rf $KEYSTORES_DIR/*
  fi

  if [ ! -d "$ALFRESCO_KEYSTORES_DIR" ]; then
    mkdir -p $ALFRESCO_KEYSTORES_DIR
  else
    rm -rf $ALFRESCO_KEYSTORES_DIR/*
  fi

  if [ ! -d "$SOLR_KEYSTORES_DIR" ]; then
    mkdir -p $SOLR_KEYSTORES_DIR
  else
    rm -rf $SOLR_KEYSTORES_DIR/*
  fi

  if [ "$ALFRESCO_VERSION" = "enterprise" ]; then
    if [ ! -d "$ZEPPELIN_KEYSTORES_DIR" ]; then
      mkdir -p $ZEPPELIN_KEYSTORES_DIR
    else
      rm -rf $ZEPPELIN_KEYSTORES_DIR/*
    fi
  fi

  if [ ! -d "$CLIENT_KEYSTORES_DIR" ]; then
    mkdir -p $CLIENT_KEYSTORES_DIR
  else
    rm -rf $CLIENT_KEYSTORES_DIR/*
  fi

  if [ ! -d "$CERTIFICATES_DIR" ]; then
    mkdir -p $CERTIFICATES_DIR
  else
    rm -rf $CERTIFICATES_DIR/*
  fi

  # Write generated passwords before any store exists, so a failed run does not leave stores with unknown passwords
  if [ -n "$GENERATED_PASSWORDS" ]; then
    (umask 077 && printf "%b" "$GENERATED_PASSWORDS" > $KEYSTORES_DIR/$GENERATED_PASSWORDS_FILE)
    echo "Generated passwords were written to $KEYSTORES_DIR/$GENERATED_PASSWORDS_FILE"
  fi

  #
  # CA
  #

  # Generate a new CA Entity
  if [ ! -d ca ]; then
    mkdir ca
  fi

  mkdir ca/certs ca/crl ca/newcerts ca/private
  chmod 700 ca/private
  touch ca/index.txt
  echo 1000 > ca/serial

  generateCaKey ca/private/ca.key.pem "$KEYSTORE_PASS"
  chmod 400 ca/private/ca.key.pem

  subjectAlternativeNames $CA_SERVER_NAME

  openssl req -config $SCRIPT_DIR/openssl.cnf \
        -key ca/private/ca.key.pem \
        -new -x509 -days $CA_VALIDITY_DURATION -sha384 -extensions v3_ca \
        -out ca/certs/ca.cert.pem \
        -subj "$CA_DNAME" \
        -passin "pass:$KEYSTORE_PASS"
  chmod 444 ca/certs/ca.cert.pem
  warnIfCertificateOutlivesCa $CERT_VALIDITY_DURATION ca/certs/ca.cert.pem

  # Generate Server Certificate for Alfresco (issued by just generated CA)
  subjectAlternativeNames $ALFRESCO_SERVER_NAME

  openssl req "${NEW_KEY_ARGS[@]}" -nodes -out $CERTIFICATES_DIR/repository.csr -keyout $CERTIFICATES_DIR/repository.key -subj "$REPO_CERT_DNAME"

  openssl ca -config $SCRIPT_DIR/openssl.cnf -extensions $(certExtension clientServer_cert) -passin "pass:$KEYSTORE_PASS" -days $CERT_VALIDITY_DURATION -batch -notext \
  -in $CERTIFICATES_DIR/repository.csr -out $CERTIFICATES_DIR/repository.cer

  openssl pkcs12 -export -out $CERTIFICATES_DIR/repository.p12 -inkey $CERTIFICATES_DIR/repository.key \
  -in $CERTIFICATES_DIR/repository.cer -password "pass:$KEYSTORE_PASS" -certfile ca/certs/ca.cert.pem

  # Server Certificate for SOLR (issued by just generated CA)
  subjectAlternativeNames $SOLR_SERVER_NAME

  openssl req "${NEW_KEY_ARGS[@]}" -nodes -out $CERTIFICATES_DIR/solr.csr -keyout $CERTIFICATES_DIR/solr.key -subj "$SOLR_CLIENT_CERT_DNAME"

  openssl ca -config $SCRIPT_DIR/openssl.cnf -extensions $(certExtension clientServer_cert) -passin "pass:$KEYSTORE_PASS" -days $CERT_VALIDITY_DURATION -batch -notext \
  -in $CERTIFICATES_DIR/solr.csr -out $CERTIFICATES_DIR/solr.cer

  openssl pkcs12 -export -out $CERTIFICATES_DIR/solr.p12 -inkey $CERTIFICATES_DIR/solr.key \
  -in $CERTIFICATES_DIR/solr.cer -password "pass:$KEYSTORE_PASS" -certfile ca/certs/ca.cert.pem

  # Client Certificate for SOLR (issued by just generated CA)
  openssl req "${NEW_KEY_ARGS[@]}" -nodes -out $CERTIFICATES_DIR/browser.csr -keyout $CERTIFICATES_DIR/browser.key \
  -subj "$BROWSER_CLIENT_CERT_DNAME"

  openssl ca -config $SCRIPT_DIR/openssl.cnf -extensions $(certExtension client_cert) -passin "pass:$KEYSTORE_PASS" -days $CERT_VALIDITY_DURATION -batch -notext \
  -in $CERTIFICATES_DIR/browser.csr -out $CERTIFICATES_DIR/browser.cer

  # The macOS Keychain imports PKCS12 files only with 3DES encryption and a SHA-1 MAC
  openssl pkcs12 -export -out $CERTIFICATES_DIR/browser.p12 -inkey $CERTIFICATES_DIR/browser.key \
  -in $CERTIFICATES_DIR/browser.cer -password "pass:$KEYSTORE_PASS" -certfile ca/certs/ca.cert.pem \
  -keypbe PBE-SHA1-3DES -certpbe PBE-SHA1-3DES -macalg sha1

  #
  # SOLR
  #

  # Include CA and Alfresco certificates in SOLR Truststore
  keytool -import -trustcacerts -noprompt -alias alfresco.ca -file ca/certs/ca.cert.pem \
  -keystore ${SOLR_KEYSTORES_DIR}/ssl.repo.client.truststore -storetype $TRUSTSTORE_TYPE -storepass "$TRUSTSTORE_PASS"

  keytool -importcert -noprompt -alias ssl.repo -file $CERTIFICATES_DIR/repository.cer \
  -keystore ${SOLR_KEYSTORES_DIR}/ssl.repo.client.truststore -storetype $TRUSTSTORE_TYPE -storepass "$TRUSTSTORE_PASS"

  keytool -importcert -noprompt -alias ssl.repo.client -file $CERTIFICATES_DIR/solr.cer \
  -keystore ${SOLR_KEYSTORES_DIR}/ssl.repo.client.truststore -storetype $TRUSTSTORE_TYPE -storepass "$TRUSTSTORE_PASS"

  # Create SOLR TrustStore password file
  echo "aliases=alfresco.ca,ssl.repo,ssl.repo.client" >> ${SOLR_KEYSTORES_DIR}/ssl-truststore-passwords.properties
  echo "keystore.password=$TRUSTSTORE_PASS" >> ${SOLR_KEYSTORES_DIR}/ssl-truststore-passwords.properties
  echo "alfresco.ca.password=$TRUSTSTORE_PASS" >> ${SOLR_KEYSTORES_DIR}/ssl-truststore-passwords.properties
  echo "ssl.repo.password=$TRUSTSTORE_PASS" >> ${SOLR_KEYSTORES_DIR}/ssl-truststore-passwords.properties
  echo "ssl.repo.client.password=$TRUSTSTORE_PASS" >> ${SOLR_KEYSTORES_DIR}/ssl-truststore-passwords.properties

  # Include SOLR Certificate in SOLR Keystore
  # Also adding CA Certificate for historical reasons
  keytool -importkeystore \
  -srckeystore $CERTIFICATES_DIR/solr.p12 -destkeystore ${SOLR_KEYSTORES_DIR}/ssl.repo.client.keystore \
  -srcstoretype PKCS12 -deststoretype $KEYSTORE_TYPE \
  -srcstorepass "$KEYSTORE_PASS" -deststorepass "$KEYSTORE_PASS" \
  -srcalias 1 -destalias ssl.repo.client \
  -srckeypass "$KEYSTORE_PASS" -destkeypass "$KEYSTORE_PASS" \
  -noprompt

  keytool -importcert -noprompt -alias ssl.alfresco.ca -file ca/certs/ca.cert.pem \
  -keystore ${SOLR_KEYSTORES_DIR}/ssl.repo.client.keystore -storetype $KEYSTORE_TYPE -storepass "$KEYSTORE_PASS"

  # Create SOLR Keystore password file
  echo "aliases=ssl.alfresco.ca,ssl.repo.client" >> ${SOLR_KEYSTORES_DIR}/ssl-keystore-passwords.properties
  echo "keystore.password=$KEYSTORE_PASS" >> ${SOLR_KEYSTORES_DIR}/ssl-keystore-passwords.properties
  echo "ssl.repo.client.password=$KEYSTORE_PASS" >> ${SOLR_KEYSTORES_DIR}/ssl-keystore-passwords.properties
  echo "ssl.alfresco.ca.password=$KEYSTORE_PASS" >> ${SOLR_KEYSTORES_DIR}/ssl-keystore-passwords.properties


  #
  # Zeppelin (SOLR JDBC)
  #

  # Copy ZEPPELIN stores
  if [ "$ALFRESCO_VERSION" = "enterprise" ]; then

    cp ${SOLR_KEYSTORES_DIR}/ssl.repo.client.keystore ${ZEPPELIN_KEYSTORES_DIR}/ssl.repo.client.keystore
    cp ${SOLR_KEYSTORES_DIR}/ssl.repo.client.truststore ${ZEPPELIN_KEYSTORES_DIR}/ssl.repo.client.truststore

  fi

  #
  # ALFRESCO
  #

  # Include CA and SOLR certificates in Alfresco Truststore
  keytool -import -trustcacerts -noprompt -alias alfresco.ca -file ca/certs/ca.cert.pem \
  -keystore ${ALFRESCO_KEYSTORES_DIR}/ssl.truststore -storetype $TRUSTSTORE_TYPE -storepass "$TRUSTSTORE_PASS"

  keytool -importcert -noprompt -alias ssl.repo.client -file $CERTIFICATES_DIR/solr.cer \
  -keystore ${ALFRESCO_KEYSTORES_DIR}/ssl.truststore -storetype $TRUSTSTORE_TYPE -storepass "$TRUSTSTORE_PASS"

  # Create Alfresco TrustStore password file
  echo "aliases=alfresco.ca,ssl.repo.client" >> ${ALFRESCO_KEYSTORES_DIR}/ssl-truststore-passwords.properties
  echo "keystore.password=$TRUSTSTORE_PASS" >> ${ALFRESCO_KEYSTORES_DIR}/ssl-truststore-passwords.properties
  echo "alfresco.ca.password=$TRUSTSTORE_PASS" >> ${ALFRESCO_KEYSTORES_DIR}/ssl-truststore-passwords.properties
  echo "ssl.repo.client=$TRUSTSTORE_PASS" >> ${ALFRESCO_KEYSTORES_DIR}/ssl-truststore-passwords.properties

  # Include Alfresco Certificate in Alfresco Keystore
  # Also adding CA Certificate for historical reasons
  keytool -importkeystore \
  -srckeystore $CERTIFICATES_DIR/repository.p12 -destkeystore ${ALFRESCO_KEYSTORES_DIR}/ssl.keystore \
  -srcstoretype PKCS12 -deststoretype $KEYSTORE_TYPE \
  -srcstorepass "$KEYSTORE_PASS" -deststorepass "$KEYSTORE_PASS" \
  -srcalias 1 -destalias ssl.repo \
  -srckeypass "$KEYSTORE_PASS" -destkeypass "$KEYSTORE_PASS" \
  -noprompt

  keytool -importcert -noprompt -alias ssl.alfresco.ca -file ca/certs/ca.cert.pem \
  -keystore ${ALFRESCO_KEYSTORES_DIR}/ssl.keystore -storetype $KEYSTORE_TYPE -storepass "$KEYSTORE_PASS"

  # Create Alfresco Keystore password file
  echo "aliases=ssl.alfresco.ca,ssl.repo" >> ${ALFRESCO_KEYSTORES_DIR}/ssl-keystore-passwords.properties
  echo "keystore.password=$KEYSTORE_PASS" >> ${ALFRESCO_KEYSTORES_DIR}/ssl-keystore-passwords.properties
  echo "ssl.repo.password=$KEYSTORE_PASS" >> ${ALFRESCO_KEYSTORES_DIR}/ssl-keystore-passwords.properties
  echo "ssl.alfresco.ca.password=$KEYSTORE_PASS" >> ${ALFRESCO_KEYSTORES_DIR}/ssl-keystore-passwords.properties

  # Generate Encryption Secret Key
  keytool -genseckey -alias metadata -keypass "$ENC_METADATA_PASS" -storepass "$ENC_STORE_PASS" -keystore ${ALFRESCO_KEYSTORES_DIR}/keystore \
  -storetype $ENC_STORE_TYPE $ENC_KEY_ALG

  # Create Alfresco Encryption password file
  echo "aliases=metadata" >> ${ALFRESCO_KEYSTORES_DIR}/keystore-passwords.properties
  echo "keystore.password=$ENC_STORE_PASS" >> ${ALFRESCO_KEYSTORES_DIR}/keystore-passwords.properties
  echo "metadata.keyData=" >> ${ALFRESCO_KEYSTORES_DIR}/keystore-passwords.properties
  echo "metadata.algorithm=$ENC_KEY_ALGORITHM" >> ${ALFRESCO_KEYSTORES_DIR}/keystore-passwords.properties
  echo "metadata.password=$ENC_METADATA_PASS" >> ${ALFRESCO_KEYSTORES_DIR}/keystore-passwords.properties


  #
  # CLIENT
  #

  # Create client (browser) certificate
  cp $CERTIFICATES_DIR/browser.p12 $CLIENT_KEYSTORES_DIR/browser.p12

  #
  # Renaming files for current Alfresco Format
  #
  if [ "$ALFRESCO_FORMAT" = "current" ]; then
    rm ${SOLR_KEYSTORES_DIR}/ssl-truststore-passwords.properties
    rm ${SOLR_KEYSTORES_DIR}/ssl-keystore-passwords.properties
    rm ${ALFRESCO_KEYSTORES_DIR}/ssl-truststore-passwords.properties
    rm ${ALFRESCO_KEYSTORES_DIR}/ssl-keystore-passwords.properties
    rm ${ALFRESCO_KEYSTORES_DIR}/keystore-passwords.properties
    mv ${SOLR_KEYSTORES_DIR}/ssl.repo.client.truststore ${SOLR_KEYSTORES_DIR}/ssl-repo-client.truststore
    mv ${SOLR_KEYSTORES_DIR}/ssl.repo.client.keystore ${SOLR_KEYSTORES_DIR}/ssl-repo-client.keystore
    if [ "$ALFRESCO_VERSION" = "enterprise" ]; then
      mv ${ZEPPELIN_KEYSTORES_DIR}/ssl.repo.client.keystore ${ZEPPELIN_KEYSTORES_DIR}/ssl-repo-client.keystore
      mv ${ZEPPELIN_KEYSTORES_DIR}/ssl.repo.client.truststore ${ZEPPELIN_KEYSTORES_DIR}/ssl-repo-client.truststore
    fi
  fi

}

# Sets variable $1 to a random password when it is empty, and records it with property name $2
function generatePasswordIfEmpty {
  if [ -z "${!1}" ]; then
    printf -v "$1" "%s" "$(openssl rand -hex 16)"
    GENERATED_PASSWORDS="${GENERATED_PASSWORDS}$2=${!1}\n"
  fi
}

# EXECUTION
# Parse params from command line
while test $# -gt 0
do
    case "$1" in
        # community, enterprise
        -alfrescoversion)
            ALFRESCO_VERSION=$2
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
        # JKS, JCEKS
        -truststoretype)
            TRUSTSTORE_TYPE=$2
            shift
        ;;
        # Password for keystores and private keys
        -keystorepass)
            KEYSTORE_PASS=$2
            shift
        ;;
        # Password for truststores
        -truststorepass)
            TRUSTSTORE_PASS=$2
            shift
        ;;
        # Password for encryption keystore
        -encstorepass)
            ENC_STORE_PASS=$2
            shift
        ;;
        # Password for encryption metadata
        -encmetadatapass)
            ENC_METADATA_PASS=$2
            shift
        ;;
        # DName for CA issuing the certificates
        -cacertdname)
            CA_DNAME="$2"
            shift
        ;;
        # DName for Repository certificate
        -repocertdname)
            REPO_CERT_DNAME="$2"
            shift
        ;;
        # DName for SOLR certificate
        -solrcertdname)
            SOLR_CLIENT_CERT_DNAME="$2"
            shift
        ;;
        # DName for Browser certificate
        -browsercertdname)
            BROWSER_CLIENT_CERT_DNAME="$2"
            shift
        ;;
        # DNS name for CA Server
        -caservername)
            CA_SERVER_NAME="$2"
            shift
        ;;
        # DNS name for Alfresco Server
        -alfrescoservername)
            ALFRESCO_SERVER_NAME="$2"
            shift
        ;;
        # DNS name for SOLR Server
        -solrservername)
            SOLR_SERVER_NAME="$2"
            shift
        ;;
        # Metadata encryption key algorithm: AES (default for "current") or DESede (default for "classic")
        -enckeyalg)
            ENC_KEY_ALGORITHM="$2"
            shift
        ;;
        # Alfresco Format: "classic" / "current" is supported only from 7.0
        -alfrescoformat)
            ALFRESCO_FORMAT="$2"
            shift
        ;;
        # Validity of Root CA certificate in days
        -cavalidityduration)
            CA_VALIDITY_DURATION="$2"
            shift
        ;;
        # Validity of the certificates signed by the Root CA, in days
        -certvalidityduration)
            CERT_VALIDITY_DURATION="$2"
            shift
        ;;
        *)
            echo "An invalid parameter was received: $1"
            echo "Allowed parameters:"
            echo "  -alfrescoversion"
            echo "  -keyalg"
            echo "  -keysize"
            echo "  -keystoretype"
            echo "  -keystorepass"
            echo "  -truststoretype"
            echo "  -truststorepass"
            echo "  -encstorepass"
            echo "  -encmetadatapass"
            echo "  -cacertdname"
            echo "  -repocertdname"
            echo "  -solrcertdname"
            echo "  -browsercertdname"
            echo "  -caservername"
            echo "  -alfrescoservername"
            echo "  -solrservername"
            echo "  -enckeyalg"
            echo "  -alfrescoformat"
            echo "  -cavalidityduration"
            echo "  -certvalidityduration"
            exit 1
        ;;
    esac
    shift
done

# Generating keystores, truststores and certificates
checkKeyAlgorithm
if ! [[ "$CA_VALIDITY_DURATION" =~ ^[0-9]+$ ]] || [ $CA_VALIDITY_DURATION -lt 1 ]; then
  echo "Validity of the Root CA must be at least 1 day"
  exit 1
fi
if ! [[ "$CERT_VALIDITY_DURATION" =~ ^[0-9]+$ ]] || [ $CERT_VALIDITY_DURATION -lt 1 ]; then
  echo "Validity of the certificates must be at least 1 day"
  exit 1
fi
generatePasswordIfEmpty KEYSTORE_PASS keystore.password
generatePasswordIfEmpty TRUSTSTORE_PASS truststore.password
generatePasswordIfEmpty ENC_STORE_PASS encryption.keystore.password
# The "current" metadata keystore is PKCS12, where keytool uses the store password for the key too
if [ "$ALFRESCO_FORMAT" == "current" ]; then
  if [ -n "$ENC_METADATA_PASS" ] && [ "$ENC_METADATA_PASS" != "$ENC_STORE_PASS" ]; then
    echo "Warning: -encmetadatapass is ignored for the \"current\" format. The metadata key uses the -encstorepass password."
  fi
  if [[ "$GENERATED_PASSWORDS" == *"encryption.keystore.password="* ]]; then
    GENERATED_PASSWORDS="${GENERATED_PASSWORDS}encryption.metadata.password=$ENC_STORE_PASS\n"
  fi
  ENC_METADATA_PASS=$ENC_STORE_PASS
fi
generatePasswordIfEmpty ENC_METADATA_PASS encryption.metadata.password
generate
