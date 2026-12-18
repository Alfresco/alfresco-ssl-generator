#! /bin/bash

set -o errexit
set -o pipefail
set -o nounset

# This script is generating metadata encryption keystore

# Load common functions and variables
SCRIPT_DIR="$(dirname "$(realpath "$0")")"
source $SCRIPT_DIR/utils.sh

# ----------
# PARAMETERS
# ----------

SERVICE_NAME=encryption
SUBFOLDER_NAME=

# Using "current" format by default (only available from ACS 7.0+)
ALFRESCO_FORMAT=current

# Encryption secret key passwords
KEYSTORE_PASS=$PASSWORD_PLACEHOLDER
KEY_PASS=$PASSWORD_PLACEHOLDER

# Metadata encryption key algorithm: AES (AES-256) or DESede.
# When empty: AES for "current" format, DESede for "classic" format
ENC_KEY_ALGORITHM=

function readKeystorePassword {
  PASSWORD=$KEYSTORE_PASS
  askForPasswordIfNeeded "Encryption Keystore"
  KEYSTORE_PASS=$PASSWORD
}

function readKeyPassword {
  PASSWORD=$KEY_PASS
  askForPasswordIfNeeded "Encryption Key"
  KEY_PASS=$PASSWORD
}

# Generates Metadata keystore
function generate {
  if [ -z "$SUBFOLDER_NAME" ]; then
    SUBFOLDER_NAME=$SERVICE_NAME
  fi

  # Encryption keystore format: PKCS12 (default for "current"), JCEKS (default for "classic")
  if [ "$ALFRESCO_FORMAT" == "current" ]; then
    ENC_STORE_TYPE=PKCS12
  else
    ENC_STORE_TYPE=JCEKS
  fi

  # Key algorithm: AES-256 for "current", DESede for "classic", unless -enckeyalg is given
  resolveEncryptionKeyAlgorithm $ALFRESCO_FORMAT

  DESTINATION_DIR=$KEYSTORES_DIR/$SUBFOLDER_NAME
  if [ ! -d $DESTINATION_DIR ]; then
    mkdir $DESTINATION_DIR
  fi

  readKeystorePassword
  # The "current" metadata keystore is PKCS12, where keytool uses the store password for the key too
  if [ "$ALFRESCO_FORMAT" == "current" ]; then
    if [ "$KEY_PASS" != "$PASSWORD_PLACEHOLDER" ] && [ "$KEY_PASS" != "$KEYSTORE_PASS" ]; then
      echo "Warning: -encmetadatapass is ignored for the \"current\" format. The metadata key uses the -encstorepass password."
    fi
    KEY_PASS=$KEYSTORE_PASS
  else
    readKeyPassword
  fi

  # Generate Encryption Secret Key
  keytool -genseckey -alias metadata -keypass "$KEY_PASS" -storepass "$KEYSTORE_PASS" -keystore ${DESTINATION_DIR}/$SERVICE_NAME.keystore \
  -storetype $ENC_STORE_TYPE $ENC_KEY_ALG

  if [ "$ALFRESCO_FORMAT" != "current" ]; then
    # Create Alfresco Encryption password file
    echo "aliases=metadata" >> ${DESTINATION_DIR}/$SERVICE_NAME-keystore-passwords.properties
    echo "keystore.password=$KEYSTORE_PASS" >> ${DESTINATION_DIR}/$SERVICE_NAME-keystore-passwords.properties
    echo "metadata.keyData=" >> ${DESTINATION_DIR}/$SERVICE_NAME-keystore-passwords.properties
    echo "metadata.algorithm=$ENC_KEY_ALGORITHM" >> ${DESTINATION_DIR}/$SERVICE_NAME-keystore-passwords.properties
    echo "metadata.password=$KEY_PASS" >> ${DESTINATION_DIR}/$SERVICE_NAME-keystore-passwords.properties
  fi
}

# EXECUTION
# Parse params from command line
while test $# -gt 0
do
    case "$1" in
        # Subfolder name, useful multiple keystores per service, if unset will take on -servicename value
        -subfoldername)
            SUBFOLDER_NAME=$2
            shift
        ;;
        # Service name
        -servicename)
            SERVICE_NAME=$2
            shift
        ;;
        # Password for encryption keystore
        -encstorepass)
            KEYSTORE_PASS=$2
            shift
        ;;
        # Password for encryption metadata
        -encmetadatapass)
            KEY_PASS=$2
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
        *)
            echo "An invalid parameter was received: $1"
            echo "Allowed parameters:"
            echo "  -subfoldername"
            echo "  -servicename"
            echo "  -encstorepass"
            echo "  -encmetadatapass"
            echo "  -enckeyalg"
            echo "  -alfrescoformat"
            exit 1
        ;;
    esac
    shift
done

# Generating CA
generate