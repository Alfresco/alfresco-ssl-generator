#! /bin/bash

set -o errexit
set -o pipefail
set -o nounset

SCRIPT_DIR="$(dirname "$(realpath "$0")")"
source ${SCRIPT_DIR}/../../ssl-tool/utils.sh

# SETTINGS
# Alfresco Format: "classic" / "current" is supported only from 7.0
ALFRESCO_FORMAT=current

echo "Generate: CA, Repository, Solr, Zeppelin"
bash ${SCRIPT_DIR}/../../ssl-tool/run.sh -alfrescoversion community -keystoretype JCEKS -truststoretype JCEKS -keystorepass keystorepass -truststorepass truststorepass -encstorepass encryption -encmetadatapass encryption -alfrescoservername localhost,test -alfrescoformat $ALFRESCO_FORMAT -cavalidityduration 1

echo "Generate sharedFileStore"
bash ${SCRIPT_DIR}/../../ssl-tool/run_additional.sh -servicename sharedFileStore -rootcapass keystorepass -keystoretype PKCS12 -keystorepass additionalkeystorepass -truststoretype JKS -truststorepass additionaltruststorepass -certdname "/C=GB/ST=UK/L=Maidenhead/O=Alfresco Software Ltd./OU=Unknown/CN=Shared File Store" -servername localhost,test -alfrescoformat $ALFRESCO_FORMAT

echo
echo "-------------Verifying results-------------"
echo

source ${SCRIPT_DIR}/test_utils.sh

echo "Checking repository"
validateValidityDays certificates/repository.cer 730
validateValidityDays ca/certs/ca.cert.pem 1
validateKeyAndSignature keystores/alfresco/ssl.keystore keystorepass ssl.repo "384-bit EC (secp384r1) key" "SHA384withECDSA"
validateNamedCurve certificates/repository.key
validateNamedCurve ca/private/ca.key.pem keystorepass
validateKeystore keystores/alfresco/ssl.keystore keystorepass JCEKS "ssl.repo" "ssl.alfresco.ca"
validateTruststore keystores/alfresco/ssl.truststore truststorepass JCEKS "alfresco.ca"
validateCertificate keystores/alfresco/ssl.keystore keystorepass "Owner: CN=Custom Alfresco Repository, OU=Unknown, O=Alfresco Software Ltd., ST=UK, C=GB"
validateCertificate keystores/alfresco/ssl.keystore keystorepass "Issuer: CN=Custom Alfresco CA, OU=Unknown, O=Alfresco Software Ltd., L=Maidenhead, ST=UK, C=GB"
validateSubjectAlternativeNames keystores/alfresco/ssl.keystore keystorepass localhost test
echo "Checking encryption"
validateEncryption keystores/alfresco/keystore encryption PKCS12 "metadata"
echo "Checking solr"
validateKeyAndSignature keystores/solr/ssl-repo-client.keystore keystorepass ssl.repo.client "384-bit EC (secp384r1) key" "SHA384withECDSA"
validateKeystore keystores/solr/ssl-repo-client.keystore keystorepass JCEKS "ssl.repo.client" "ssl.alfresco.ca"
validateTruststore keystores/solr/ssl-repo-client.truststore truststorepass JCEKS "alfresco.ca"
validateCertificate keystores/solr/ssl-repo-client.keystore keystorepass "Owner: CN=Custom Alfresco Repository Client, OU=Unknown, O=Alfresco Software Ltd., ST=UK, C=GB"
validateCertificate keystores/solr/ssl-repo-client.keystore keystorepass "Issuer: CN=Custom Alfresco CA, OU=Unknown, O=Alfresco Software Ltd., L=Maidenhead, ST=UK, C=GB"
validateSubjectAlternativeNames keystores/solr/ssl-repo-client.keystore keystorepass localhost
validateSubjectAlternativeNamesNotFound keystores/solr/ssl-repo-client.keystore keystorepass test
echo "Checking solr browser"
validateKeystore keystores/client/browser.p12 keystorepass PKCS12 "1"
validateCertificate keystores/client/browser.p12 keystorepass "Owner: CN=Custom Browser Client, OU=Unknown, O=Alfresco Software Ltd., ST=UK, C=GB"
validateCertificate keystores/client/browser.p12 keystorepass "Issuer: CN=Custom Alfresco CA, OU=Unknown, O=Alfresco Software Ltd., L=Maidenhead, ST=UK, C=GB"
validateBrowserP12 keystores/client/browser.p12 keystorepass

echo "Checking sharedFileStore"
validateKeystore keystores/sharedFileStore/sharedFileStore.keystore additionalkeystorepass PKCS12 "sharedfilestore" "ssl.alfresco.ca"
validateTruststore keystores/sharedFileStore/sharedFileStore.truststore additionaltruststorepass JKS "alfresco.ca"
validateCertificate keystores/sharedFileStore/sharedFileStore.keystore additionalkeystorepass "Owner: CN=Shared File Store, OU=Unknown, O=Alfresco Software Ltd., ST=UK, C=GB"
validateCertificate keystores/sharedFileStore/sharedFileStore.keystore additionalkeystorepass "Issuer: CN=Custom Alfresco CA, OU=Unknown, O=Alfresco Software Ltd., L=Maidenhead, ST=UK, C=GB"
validateSubjectAlternativeNames keystores/sharedFileStore/sharedFileStore.keystore additionalkeystorepass localhost test
echo "Checking weak RSA key sizes are refused"
mkdir -p weak
(cd weak && expectFailureWithMessage "run.sh with RSA 2048" "RSA key size must be" bash ${SCRIPT_DIR}/../../ssl-tool/run.sh -keyalg rsa -keysize 2048)
(cd weak && expectFailureWithMessage "run.sh with -keysize 2048 and no -keyalg" "RSA key size must be" bash ${SCRIPT_DIR}/../../ssl-tool/run.sh -keysize 2048)

echo "Checking run.sh with -keysize and no -keyalg makes RSA keys"
mkdir -p rsaimplied
(cd rsaimplied && bash ${SCRIPT_DIR}/../../ssl-tool/run.sh -alfrescoversion community -keysize 4096 -keystorepass keystorepass -truststorepass truststorepass -encstorepass encryption -encmetadatapass encryption -alfrescoformat $ALFRESCO_FORMAT -certvalidityduration 400 > /dev/null)
validateKeyAndSignature rsaimplied/keystores/alfresco/ssl.keystore keystorepass ssl.repo "4096-bit RSA key" "SHA384withRSA"
validateValidityDays rsaimplied/certificates/repository.cer 400
(cd weak && expectFailureWithMessage "run.sh with a certificate validity of 0 days" "Validity of the certificates must be" bash ${SCRIPT_DIR}/../../ssl-tool/run.sh -certvalidityduration 0)

echo "Checking run.sh with -keyalg RSA, in upper case"
mkdir -p rsa
(cd rsa && bash ${SCRIPT_DIR}/../../ssl-tool/run.sh -alfrescoversion community -keyalg RSA -keysize 3072 -keystoretype JCEKS -truststoretype JCEKS -keystorepass keystorepass -truststorepass truststorepass -encstorepass encryption -encmetadatapass encryption -alfrescoformat $ALFRESCO_FORMAT > /dev/null)
validateKeyAndSignature rsa/keystores/alfresco/ssl.keystore keystorepass ssl.repo "3072-bit RSA key" "SHA384withRSA"
validateKeyAndSignature rsa/keystores/alfresco/ssl.truststore truststorepass alfresco.ca "3072-bit RSA key" "SHA384withRSA"
validateValidityDays rsa/ca/certs/ca.cert.pem 1825
validateValidityDays rsa/certificates/repository.cer 730

echo "Checking run.sh without passwords generates random ones"
mkdir -p random
(cd random && bash ${SCRIPT_DIR}/../../ssl-tool/run.sh -alfrescoversion community -keystoretype JCEKS -truststoretype JCEKS -alfrescoformat $ALFRESCO_FORMAT > /dev/null)
PASSWORDS_FILE=random/keystores/passwords.properties
if [ ! -f $PASSWORDS_FILE ] || [ "$(wc -l < $PASSWORDS_FILE | tr -d ' ')" != "4" ]; then
  echo "Expected 4 generated passwords in $PASSWORDS_FILE"
  exit 1
fi
validateOwnerOnly $PASSWORDS_FILE
if [ -f keystores/passwords.properties ]; then
  echo "No passwords file expected when every password is given"
  exit 1
fi
RANDOM_KEYSTORE_PASS=$(sed -n 's/^keystore.password=//p' $PASSWORDS_FILE)
RANDOM_TRUSTSTORE_PASS=$(sed -n 's/^truststore.password=//p' $PASSWORDS_FILE)
RANDOM_ENC_STORE_PASS=$(sed -n 's/^encryption.keystore.password=//p' $PASSWORDS_FILE)
# The "current" metadata keystore is PKCS12: the metadata key uses the keystore password
validatePropertyLine $PASSWORDS_FILE "encryption.metadata.password=$RANDOM_ENC_STORE_PASS"
validateEncryption random/keystores/alfresco/keystore $RANDOM_ENC_STORE_PASS PKCS12 "metadata"
validateKeystore random/keystores/alfresco/ssl.keystore $RANDOM_KEYSTORE_PASS JCEKS "ssl.repo" "ssl.alfresco.ca"
validateTruststore random/keystores/alfresco/ssl.truststore $RANDOM_TRUSTSTORE_PASS JCEKS "alfresco.ca"
if [ "$RANDOM_KEYSTORE_PASS" == "keystore" ] || [ "$RANDOM_KEYSTORE_PASS" == "$RANDOM_TRUSTSTORE_PASS" ]; then
  echo "Generated passwords must be random and different"
  exit 1
fi

echo "Checking run.sh with -encmetadatapass and no -encstorepass records the real metadata password"
mkdir -p metaonly
(cd metaonly && bash ${SCRIPT_DIR}/../../ssl-tool/run.sh -alfrescoversion community -keystorepass keystorepass -truststorepass truststorepass -encmetadatapass ignored -alfrescoformat current > /dev/null)
PASSWORDS_FILE=metaonly/keystores/passwords.properties
METAONLY_ENC_STORE_PASS=$(sed -n 's/^encryption.keystore.password=//p' $PASSWORDS_FILE)
validatePropertyLine $PASSWORDS_FILE "encryption.metadata.password=$METAONLY_ENC_STORE_PASS"
validateEncryption metaonly/keystores/alfresco/keystore $METAONLY_ENC_STORE_PASS PKCS12 "metadata"

echo "Checking run.sh in classic format uses a DESede metadata key, or AES with -enckeyalg AES"
mkdir -p classic classicaes
(cd classic && bash ${SCRIPT_DIR}/../../ssl-tool/run.sh -alfrescoversion community -keystorepass keystorepass -truststorepass truststorepass -encstorepass encryption -encmetadatapass metadata -alfrescoformat classic > /dev/null)
validateEncryption classic/keystores/alfresco/keystore encryption JCEKS "metadata"
validatePropertyLine classic/keystores/alfresco/keystore-passwords.properties "metadata.algorithm=DESede"
validatePropertyLine classic/keystores/alfresco/keystore-passwords.properties "metadata.password=metadata"
(cd classicaes && bash ${SCRIPT_DIR}/../../ssl-tool/run.sh -alfrescoversion community -keystorepass keystorepass -truststorepass truststorepass -encstorepass encryption -encmetadatapass metadata -alfrescoformat classic -enckeyalg aes > /dev/null)
validatePropertyLine classicaes/keystores/alfresco/keystore-passwords.properties "metadata.algorithm=AES"

echo "Checking run.sh refuses an invalid Root CA validity before it writes any file"
mkdir -p badca
(cd badca && expectFailureWithMessage "run.sh with a Root CA validity of abc" "Validity of the Root CA must be" bash ${SCRIPT_DIR}/../../ssl-tool/run.sh -cavalidityduration abc)
if [ -e badca/keystores ]; then
  echo "run.sh must not create the keystores folder when the Root CA validity is invalid"
  exit 1
fi

echo "Checking run.sh ignores hidden files in the keystores folder"
mkdir -p hidden/keystores
touch hidden/keystores/.DS_Store
(cd hidden && bash ${SCRIPT_DIR}/../../ssl-tool/run.sh -alfrescoversion community -keystorepass keystorepass -truststorepass truststorepass -encstorepass encryption -encmetadatapass encryption -alfrescoformat $ALFRESCO_FORMAT > /dev/null)
if [ ! -f hidden/keystores/alfresco/ssl.keystore ]; then
  echo "run.sh must generate the stores when the keystores folder has only hidden files"
  exit 1
fi

echo "Success"