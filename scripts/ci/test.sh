#! /bin/bash

set -o errexit
set -o pipefail
set -o nounset

SCRIPT_DIR="$(dirname "$(realpath "$0")")"
source ${SCRIPT_DIR}/../../ssl-tool/utils.sh

# SETTINGS
ALFRESCO_FORMAT=current

echo "Generate: CA, Repository, Solr, Zeppelin"
#CA
bash ${SCRIPT_DIR}/../../ssl-tool/run_ca.sh -keystorepass capass -certdname "/C=GB/ST=UK/L=Maidenhead/O=Alfresco Software Ltd./OU=Unknown/CN=Custom Alfresco CA" -servername localhost -validityduration 1
#Alfresco Repository
bash ${SCRIPT_DIR}/../../ssl-tool/run_additional.sh -servicename alfresco -alias repository -rootcapass capass -keystoretype JCEKS -keystorepass alfrescokeystorepass -truststoretype PKCS12 -truststorepass alfrescotruststorepass -certdname "/C=GB/ST=UK/L=Maidenhead/O=Alfresco Software Ltd./OU=Unknown/CN=Custom Alfresco Repository" -servername localhost -alfrescoformat $ALFRESCO_FORMAT
#Alfresco Metadata encryption
bash ${SCRIPT_DIR}/../../ssl-tool/run_encryption.sh -subfoldername alfresco -servicename encryption -encstorepass encryptionpass -encmetadatapass oKIWzVdEdA -alfrescoformat $ALFRESCO_FORMAT
#Solr
bash ${SCRIPT_DIR}/../../ssl-tool/run_additional.sh -servicename solr -rootcapass capass -keystoretype JCEKS -keystorepass solrkeystorepass -truststoretype JCEKS -truststorepass solrtruststorepass -certdname "/C=GB/ST=UK/L=Maidenhead/O=Alfresco Software Ltd./OU=Unknown/CN=Custom Alfresco Repository Client" -servername localhost -alfrescoformat $ALFRESCO_FORMAT
#Zeppelin (copy of Solr)
ZEPPELIN_DIR=$KEYSTORES_DIR/zeppelin
if [ -d $ZEPPELIN_DIR ]; then
  rm -rf $ZEPPELIN_DIR/*
else
  mkdir $ZEPPELIN_DIR
fi
cp $KEYSTORES_DIR/solr/solr.keystore $ZEPPELIN_DIR/zeppelin.keystore
cp $KEYSTORES_DIR/solr/solr.truststore $ZEPPELIN_DIR/zeppelin.truststore
#Solr browser
bash ${SCRIPT_DIR}/../../ssl-tool/run_additional.sh -subfoldername client -servicename browser -role client -rootcapass capass -keystoretype PKCS12 -keystorepass browserkeystorepass -notruststore -certdname "/C=GB/ST=UK/L=Maidenhead/O=Alfresco Software Ltd./OU=Unknown/CN=Custom Browser Client" -alfrescoformat $ALFRESCO_FORMAT


echo "Generate sharedFileStore"
bash ${SCRIPT_DIR}/../../ssl-tool/run_additional.sh -servicename sharedFileStore -rootcapass capass -keyalg RSA -keysize 3072 -validityduration 30 -keystoretype PKCS12 -keystorepass sharedfilestorekeystorepass -truststoretype JKS -truststorepass sharedfilestoretruststorepass -certdname "/C=GB/ST=UK/L=Maidenhead/O=Alfresco Software Ltd./OU=Unknown/CN=Shared File Store" -servername localhost,test -alfrescoformat $ALFRESCO_FORMAT

#Transform Router
bash ${SCRIPT_DIR}/../../ssl-tool/run_additional.sh -servicename transformRouter -alias transformRouter_client -role client -rootcapass capass -keystoretype JCEKS -keystorepass transformrouterclientpass -truststoretype JCEKS -truststorepass transformrouterclientpass -certdname "/C=GB/ST=UK/L=Maidenhead/O=Alfresco Software Ltd./OU=Unknown/CN=Transform Router Client" -alfrescoformat $ALFRESCO_FORMAT
bash ${SCRIPT_DIR}/../../ssl-tool/run_additional.sh -servicename transformRouter -alias transformRouter_server -role server -rootcapass capass -keystoretype JCEKS -keystorepass transformrouterserverpass -truststoretype JCEKS -truststorepass transformrouterserverpass -certdname "/C=GB/ST=UK/L=Maidenhead/O=Alfresco Software Ltd./OU=Unknown/CN=Transform Router Server" -servername localhost -alfrescoformat $ALFRESCO_FORMAT

echo "Generate elasticsearch"
bash ${SCRIPT_DIR}/../../ssl-tool/run_additional.sh -servicename elasticsearch -rootcapass capass -keystoretype JKS -keystorepass elasticsearchkeystorepass -truststoretype JKS -truststorepass elasticsearchtruststorepass -certdname "/C=GB/ST=UK/L=Maidenhead/O=Alfresco Software Ltd./OU=Unknown/CN=Elasticsearch" -servername localhost,elasticsearch -alfrescoformat $ALFRESCO_FORMAT

echo "Generate liveIndexing"
bash ${SCRIPT_DIR}/../../ssl-tool/run_additional.sh -servicename liveIndexing -rootcapass capass -keystoretype JCEKS -keystorepass liveindexingkeystorepass -truststoretype JCEKS -truststorepass liveindexingtruststorepass -certdname "/C=GB/ST=UK/L=Maidenhead/O=Alfresco Software Ltd./OU=Unknown/CN=Live Indexing" -servername localhost,live-indexing -alfrescoformat $ALFRESCO_FORMAT

echo "Generate liveReindexing"
bash ${SCRIPT_DIR}/../../ssl-tool/run_additional.sh -servicename liveReindexing -rootcapass capass -keystoretype JCEKS -keystorepass livereindexingkeystorepass -truststoretype JCEKS -truststorepass livereindexingtruststorepass -certdname "/C=GB/ST=UK/L=Maidenhead/O=Alfresco Software Ltd./OU=Unknown/CN=Live Reindexing" -servername localhost,live-reindexing -alfrescoformat $ALFRESCO_FORMAT

echo
echo "-------------Verifying results-------------"
echo

source ${SCRIPT_DIR}/test_utils.sh

echo "Checking repository"
validateValidityDays certificates/alfresco.cer 730
validateKeyAndSignature keystores/alfresco/alfresco.truststore alfrescotruststorepass alfresco.ca "384-bit EC (secp384r1) key" "SHA384withECDSA"
validateKeyAndSignature keystores/alfresco/alfresco.keystore alfrescokeystorepass repository "384-bit EC (secp384r1) key" "SHA384withECDSA"
validateKeystore keystores/alfresco/alfresco.keystore alfrescokeystorepass JCEKS "repository" "ssl.alfresco.ca"
validateTruststore keystores/alfresco/alfresco.truststore alfrescotruststorepass PKCS12 "alfresco.ca"
validateCertificate keystores/alfresco/alfresco.keystore alfrescokeystorepass "Owner: CN=Custom Alfresco Repository, OU=Unknown, O=Alfresco Software Ltd., ST=UK, C=GB"
validateCertificate keystores/alfresco/alfresco.keystore alfrescokeystorepass "Issuer: CN=Custom Alfresco CA, OU=Unknown, O=Alfresco Software Ltd., L=Maidenhead, ST=UK, C=GB"
echo "Checking encryption"
validateEncryption keystores/alfresco/encryption.keystore encryptionpass PKCS12 "metadata"
echo "Checking solr"
validateKeyAndSignature keystores/solr/solr.keystore solrkeystorepass solr "384-bit EC (secp384r1) key" "SHA384withECDSA"
validateNamedCurve certificates/solr.key
validateNamedCurve ca/private/ca.key.pem capass
validateKeystore keystores/solr/solr.keystore solrkeystorepass JCEKS "solr" "ssl.alfresco.ca"
validateTruststore keystores/solr/solr.truststore solrtruststorepass JCEKS "alfresco.ca"
validateCertificate keystores/solr/solr.keystore solrkeystorepass "Owner: CN=Custom Alfresco Repository Client, OU=Unknown, O=Alfresco Software Ltd., ST=UK, C=GB"
validateCertificate keystores/solr/solr.keystore solrkeystorepass "Issuer: CN=Custom Alfresco CA, OU=Unknown, O=Alfresco Software Ltd., L=Maidenhead, ST=UK, C=GB"
validateSubjectAlternativeNames keystores/solr/solr.keystore solrkeystorepass localhost
validateSubjectAlternativeNamesNotFound keystores/solr/solr.keystore solrkeystorepass test
echo "Checking solr browser"
validateKeystore keystores/client/browser_client.keystore browserkeystorepass PKCS12 "browser"
validateCertificate keystores/client/browser_client.keystore browserkeystorepass "Owner: CN=Custom Browser Client, OU=Unknown, O=Alfresco Software Ltd., ST=UK, C=GB"
validateCertificate keystores/client/browser_client.keystore browserkeystorepass "Issuer: CN=Custom Alfresco CA, OU=Unknown, O=Alfresco Software Ltd., L=Maidenhead, ST=UK, C=GB"
validateBrowserP12 keystores/client/browser_client.p12 browserkeystorepass
validateCertificate keystores/client/browser_client.p12 browserkeystorepass "Owner: CN=Custom Browser Client, OU=Unknown, O=Alfresco Software Ltd., ST=UK, C=GB"

echo "Checking sharedFileStore"
validateValidityDays certificates/sharedFileStore.cer 30
validateKeyAndSignature keystores/sharedFileStore/sharedFileStore.keystore sharedfilestorekeystorepass sharedfilestore "3072-bit RSA key" "SHA384withECDSA"
validateKeystore keystores/sharedFileStore/sharedFileStore.keystore sharedfilestorekeystorepass PKCS12 "sharedfilestore" "ssl.alfresco.ca"
validateTruststore keystores/sharedFileStore/sharedFileStore.truststore sharedfilestoretruststorepass JKS "alfresco.ca"
validateCertificate keystores/sharedFileStore/sharedFileStore.keystore sharedfilestorekeystorepass "Owner: CN=Shared File Store, OU=Unknown, O=Alfresco Software Ltd., ST=UK, C=GB"
validateCertificate keystores/sharedFileStore/sharedFileStore.keystore sharedfilestorekeystorepass "Issuer: CN=Custom Alfresco CA, OU=Unknown, O=Alfresco Software Ltd., L=Maidenhead, ST=UK, C=GB"
validateSubjectAlternativeNames keystores/sharedFileStore/sharedFileStore.keystore sharedfilestorekeystorepass localhost test

echo "Checking transformRouter client"
validateKeystore keystores/transformRouter/transformRouter_client.keystore transformrouterclientpass JCEKS "transformrouter_client" "ssl.alfresco.ca"
validateTruststore keystores/transformRouter/transformRouter_client.truststore transformrouterclientpass JCEKS "alfresco.ca"
validateCertificate keystores/transformRouter/transformRouter_client.keystore transformrouterclientpass "Owner: CN=Transform Router Client, OU=Unknown, O=Alfresco Software Ltd., ST=UK, C=GB"
validateCertificate keystores/transformRouter/transformRouter_client.keystore transformrouterclientpass "Issuer: CN=Custom Alfresco CA, OU=Unknown, O=Alfresco Software Ltd., L=Maidenhead, ST=UK, C=GB"

echo "Checking transformRouter server"
validateKeystore keystores/transformRouter/transformRouter_server.keystore transformrouterserverpass JCEKS "transformrouter_server" "ssl.alfresco.ca"
validateTruststore keystores/transformRouter/transformRouter_server.truststore transformrouterserverpass JCEKS "alfresco.ca"
validateCertificate keystores/transformRouter/transformRouter_server.keystore transformrouterserverpass "Owner: CN=Transform Router Server, OU=Unknown, O=Alfresco Software Ltd., ST=UK, C=GB"
validateCertificate keystores/transformRouter/transformRouter_server.keystore transformrouterserverpass "Issuer: CN=Custom Alfresco CA, OU=Unknown, O=Alfresco Software Ltd., L=Maidenhead, ST=UK, C=GB"
validateSubjectAlternativeNames keystores/transformRouter/transformRouter_server.keystore transformrouterserverpass localhost
validateSubjectAlternativeNamesNotFound keystores/transformRouter/transformRouter_server.keystore transformrouterserverpass test

echo "Checking elasticsearch"
validateKeystore keystores/elasticsearch/elasticsearch.keystore elasticsearchkeystorepass JKS "elasticsearch" "ssl.alfresco.ca"
validateTruststore keystores/elasticsearch/elasticsearch.truststore elasticsearchtruststorepass JKS "alfresco.ca"
validateCertificate keystores/elasticsearch/elasticsearch.keystore elasticsearchkeystorepass "Owner: CN=Elasticsearch, OU=Unknown, O=Alfresco Software Ltd., ST=UK, C=GB"
validateCertificate keystores/elasticsearch/elasticsearch.keystore elasticsearchkeystorepass "Issuer: CN=Custom Alfresco CA, OU=Unknown, O=Alfresco Software Ltd., L=Maidenhead, ST=UK, C=GB"
validateSubjectAlternativeNames keystores/elasticsearch/elasticsearch.keystore elasticsearchkeystorepass localhost elasticsearch

echo "Checking liveIndexing"
validateKeystore keystores/liveIndexing/liveIndexing.keystore liveindexingkeystorepass JCEKS "liveindexing" "ssl.alfresco.ca"
validateTruststore keystores/liveIndexing/liveIndexing.truststore liveindexingtruststorepass JCEKS "alfresco.ca"
validateCertificate keystores/liveIndexing/liveIndexing.keystore liveindexingkeystorepass "Owner: CN=Live Indexing, OU=Unknown, O=Alfresco Software Ltd., ST=UK, C=GB"
validateCertificate keystores/liveIndexing/liveIndexing.keystore liveindexingkeystorepass "Issuer: CN=Custom Alfresco CA, OU=Unknown, O=Alfresco Software Ltd., L=Maidenhead, ST=UK, C=GB"
validateSubjectAlternativeNames keystores/liveIndexing/liveIndexing.keystore liveindexingkeystorepass localhost live-indexing

echo "Checking liveReindexing"
validateKeystore keystores/liveReindexing/liveReindexing.keystore livereindexingkeystorepass JCEKS "livereindexing" "ssl.alfresco.ca"
validateTruststore keystores/liveReindexing/liveReindexing.truststore livereindexingtruststorepass JCEKS "alfresco.ca"
validateCertificate keystores/liveReindexing/liveReindexing.keystore livereindexingkeystorepass "Owner: CN=Live Reindexing, OU=Unknown, O=Alfresco Software Ltd., ST=UK, C=GB"
validateCertificate keystores/liveReindexing/liveReindexing.keystore livereindexingkeystorepass "Issuer: CN=Custom Alfresco CA, OU=Unknown, O=Alfresco Software Ltd., L=Maidenhead, ST=UK, C=GB"
validateSubjectAlternativeNames keystores/liveReindexing/liveReindexing.keystore livereindexingkeystorepass localhost live-reindexing

echo "Checking weak RSA key sizes and unknown key algorithms are refused"
expectFailureWithMessage "run_ca.sh with RSA 2048" "RSA key size must be" bash ${SCRIPT_DIR}/../../ssl-tool/run_ca.sh -keyalg rsa -keysize 2048 -keystorepass capass
expectFailureWithMessage "run_additional.sh with RSA 2048" "RSA key size must be" bash ${SCRIPT_DIR}/../../ssl-tool/run_additional.sh -servicename weak -rootcapass capass -keyalg rsa -keysize 2048 -keystorepass weakpass -truststorepass weakpass
expectFailureWithMessage "run_additional.sh with a non numeric key size" "RSA key size must be" bash ${SCRIPT_DIR}/../../ssl-tool/run_additional.sh -servicename weak -rootcapass capass -keyalg rsa -keysize big -keystorepass weakpass -truststorepass weakpass
expectFailureWithMessage "run_additional.sh with a validity of 0 days" "Validity of the certificate must be" bash ${SCRIPT_DIR}/../../ssl-tool/run_additional.sh -servicename weak -rootcapass capass -validityduration 0 -keystorepass weakpass -truststorepass weakpass
expectFailureWithMessage "run_additional.sh with an unknown key algorithm" "Unsupported key algorithm" bash ${SCRIPT_DIR}/../../ssl-tool/run_additional.sh -servicename weak -rootcapass capass -keyalg dsa -keystorepass weakpass -truststorepass weakpass
expectFailureWithMessage "run_additional.sh with -keysize 2048 and no -keyalg" "RSA key size must be" bash ${SCRIPT_DIR}/../../ssl-tool/run_additional.sh -servicename weak -rootcapass capass -keysize 2048 -keystorepass weakpass -truststorepass weakpass

echo "Checking run_encryption.sh in classic format"
bash ${SCRIPT_DIR}/../../ssl-tool/run_encryption.sh -subfoldername classicDefault -servicename encryption -encstorepass encryptionpass -encmetadatapass metadatapass -alfrescoformat classic
validateEncryption keystores/classicDefault/encryption.keystore encryptionpass JCEKS "metadata"
validatePropertyLine keystores/classicDefault/encryption-keystore-passwords.properties "metadata.algorithm=DESede"
bash ${SCRIPT_DIR}/../../ssl-tool/run_encryption.sh -subfoldername classicAes -servicename encryption -encstorepass encryptionpass -encmetadatapass metadatapass -alfrescoformat classic -enckeyalg aes
validateEncryption keystores/classicAes/encryption.keystore encryptionpass JCEKS "metadata"
validatePropertyLine keystores/classicAes/encryption-keystore-passwords.properties "metadata.algorithm=AES"
echo "Checking run_encryption.sh in current format uses the keystore password for the metadata key"
output=$(bash ${SCRIPT_DIR}/../../ssl-tool/run_encryption.sh -subfoldername currentKeyPass -servicename encryption -encstorepass encryptionpass -encmetadatapass metadatapass -alfrescoformat current 2>&1)
if ! grep -qF "Warning: -encmetadatapass is ignored" <<< "$output"; then
  echo "Expected a warning for -encmetadatapass in current format, found:"
  echo "$output"
  exit 1
fi
validateEncryption keystores/currentKeyPass/encryption.keystore encryptionpass PKCS12 "metadata"
# No prompt for the metadata password: stdin is empty
bash ${SCRIPT_DIR}/../../ssl-tool/run_encryption.sh -subfoldername currentNoKeyPass -servicename encryption -encstorepass encryptionpass -alfrescoformat current < /dev/null > /dev/null
validateEncryption keystores/currentNoKeyPass/encryption.keystore encryptionpass PKCS12 "metadata"
expectFailureWithMessage "run_encryption.sh with an unknown key algorithm" "Unsupported encryption key algorithm" bash ${SCRIPT_DIR}/../../ssl-tool/run_encryption.sh -subfoldername bad -encstorepass encryptionpass -encmetadatapass metadatapass -enckeyalg RC4

echo "Success"