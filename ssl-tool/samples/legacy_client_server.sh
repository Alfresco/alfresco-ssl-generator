#! /bin/bash

set -o errexit
set -o pipefail
set -o nounset

SCRIPT_DIR="$(dirname "$(realpath "$0")")"
source ${SCRIPT_DIR}/../utils.sh

# SETTINGS
# Alfresco Format: "classic" / "current" is supported only from 7.0
ALFRESCO_FORMAT=current

#CA, Repository, Solr, Zeppelin
bash ${SCRIPT_DIR}/../run.sh -alfrescoversion community -keystoretype JCEKS -truststoretype JCEKS -keystorepass kT9X6oe68t -truststorepass kT9X6oe68t -encstorepass mp6yc0UD9e -encmetadatapass oKIWzVdEdA -alfrescoformat $ALFRESCO_FORMAT -cavalidityduration 1

#Shared file store
bash ${SCRIPT_DIR}/../run_additional.sh -servicename sharedFileStore -alias sharedFileStore_server -role server -rootcapass kT9X6oe68t -keystoretype JCEKS -keystorepass kT9X6oe68t -truststoretype JCEKS -truststorepass kT9X6oe68t -certdname "/C=GB/ST=UK/L=Maidenhead/O=Alfresco Software Ltd./OU=Unknown/CN=Shared File Store Server" -servername localhost -alfrescoformat $ALFRESCO_FORMAT

#Transform Router
bash ${SCRIPT_DIR}/../run_additional.sh -servicename transformRouter -alias transformRouter_client -role client -rootcapass kT9X6oe68t -keystoretype JCEKS -keystorepass kT9X6oe68t -truststoretype JCEKS -truststorepass kT9X6oe68t -certdname "/C=GB/ST=UK/L=Maidenhead/O=Alfresco Software Ltd./OU=Unknown/CN=Transform Router Client" -alfrescoformat $ALFRESCO_FORMAT
bash ${SCRIPT_DIR}/../run_additional.sh -servicename transformRouter -alias transformRouter_server -role server -rootcapass kT9X6oe68t -keystoretype JCEKS -keystorepass kT9X6oe68t -truststoretype JCEKS -truststorepass kT9X6oe68t -certdname "/C=GB/ST=UK/L=Maidenhead/O=Alfresco Software Ltd./OU=Unknown/CN=Transform Router Server" -servername localhost -alfrescoformat $ALFRESCO_FORMAT

#T-Engine AIO
bash ${SCRIPT_DIR}/../run_additional.sh -servicename tengineAIO -alias tengineAIO_client -role client -rootcapass kT9X6oe68t -keystoretype JCEKS -keystorepass kT9X6oe68t -truststoretype JCEKS -truststorepass kT9X6oe68t -certdname "/C=GB/ST=UK/L=Maidenhead/O=Alfresco Software Ltd./OU=Unknown/CN=T-Engine AIO Client" -alfrescoformat $ALFRESCO_FORMAT
bash ${SCRIPT_DIR}/../run_additional.sh -servicename tengineAIO -alias tengineAIO_server -role server -rootcapass kT9X6oe68t -keystoretype JCEKS -keystorepass kT9X6oe68t -truststoretype JCEKS -truststorepass kT9X6oe68t -certdname "/C=GB/ST=UK/L=Maidenhead/O=Alfresco Software Ltd./OU=Unknown/CN=T-Engine AIO Server" -servername localhost -alfrescoformat $ALFRESCO_FORMAT

#T-Engine Imagemagick
bash ${SCRIPT_DIR}/../run_additional.sh -servicename tengineImageMagick -alias tengineImageMagick_client -role client -rootcapass kT9X6oe68t -keystoretype JCEKS -keystorepass kT9X6oe68t -truststoretype JCEKS -truststorepass kT9X6oe68t -certdname "/C=GB/ST=UK/L=Maidenhead/O=Alfresco Software Ltd./OU=Unknown/CN=T-Engine ImageMagick Client" -alfrescoformat $ALFRESCO_FORMAT
bash ${SCRIPT_DIR}/../run_additional.sh -servicename tengineImageMagick -alias tengineImageMagick_server -role server -rootcapass kT9X6oe68t -keystoretype JCEKS -keystorepass kT9X6oe68t -truststoretype JCEKS -truststorepass kT9X6oe68t -certdname "/C=GB/ST=UK/L=Maidenhead/O=Alfresco Software Ltd./OU=Unknown/CN=T-Engine ImageMagick Server" -servername localhost -alfrescoformat $ALFRESCO_FORMAT
#T-Engine Libreoffice
bash ${SCRIPT_DIR}/../run_additional.sh -servicename tengineLibreOffice -alias tengineLibreOffice_client -role client -rootcapass kT9X6oe68t -keystoretype JCEKS -keystorepass kT9X6oe68t -truststoretype JCEKS -truststorepass kT9X6oe68t -certdname "/C=GB/ST=UK/L=Maidenhead/O=Alfresco Software Ltd./OU=Unknown/CN=T-Engine LibreOffice Client" -alfrescoformat $ALFRESCO_FORMAT
bash ${SCRIPT_DIR}/../run_additional.sh -servicename tengineLibreOffice -alias tengineLibreOffice_server -role server -rootcapass kT9X6oe68t -keystoretype JCEKS -keystorepass kT9X6oe68t -truststoretype JCEKS -truststorepass kT9X6oe68t -certdname "/C=GB/ST=UK/L=Maidenhead/O=Alfresco Software Ltd./OU=Unknown/CN=T-Engine LibreOffice Server" -servername localhost -alfrescoformat $ALFRESCO_FORMAT
#T-Engine Pdfrenderer
bash ${SCRIPT_DIR}/../run_additional.sh -servicename tenginePdfRenderer -alias tenginePdfRenderer_client -role client -rootcapass kT9X6oe68t -keystoretype JCEKS -keystorepass kT9X6oe68t -truststoretype JCEKS -truststorepass kT9X6oe68t -certdname "/C=GB/ST=UK/L=Maidenhead/O=Alfresco Software Ltd./OU=Unknown/CN=T-Engine PdfRenderer Client" -alfrescoformat $ALFRESCO_FORMAT
bash ${SCRIPT_DIR}/../run_additional.sh -servicename tenginePdfRenderer -alias tenginePdfRenderer_server -role server -rootcapass kT9X6oe68t -keystoretype JCEKS -keystorepass kT9X6oe68t -truststoretype JCEKS -truststorepass kT9X6oe68t -certdname "/C=GB/ST=UK/L=Maidenhead/O=Alfresco Software Ltd./OU=Unknown/CN=T-Engine PdfRenderer Server" -servername localhost -alfrescoformat $ALFRESCO_FORMAT
#T-Engine Tika
bash ${SCRIPT_DIR}/../run_additional.sh -servicename tengineTika -alias tengineTika_client -role client -rootcapass kT9X6oe68t -keystoretype JCEKS -keystorepass kT9X6oe68t -truststoretype JCEKS -truststorepass kT9X6oe68t -certdname "/C=GB/ST=UK/L=Maidenhead/O=Alfresco Software Ltd./OU=Unknown/CN=T-Engine Tika Client" -alfrescoformat $ALFRESCO_FORMAT
bash ${SCRIPT_DIR}/../run_additional.sh -servicename tengineTika -alias tengineTika_server -role server -rootcapass kT9X6oe68t -keystoretype JCEKS -keystorepass kT9X6oe68t -truststoretype JCEKS -truststorepass kT9X6oe68t -certdname "/C=GB/ST=UK/L=Maidenhead/O=Alfresco Software Ltd./OU=Unknown/CN=T-Engine Tika Server" -servername localhost -alfrescoformat $ALFRESCO_FORMAT
#T-Engine Misc
bash ${SCRIPT_DIR}/../run_additional.sh -servicename tengineMisc -alias tengineMisc_client -role client -rootcapass kT9X6oe68t -keystoretype JCEKS -keystorepass kT9X6oe68t -truststoretype JCEKS -truststorepass kT9X6oe68t -certdname "/C=GB/ST=UK/L=Maidenhead/O=Alfresco Software Ltd./OU=Unknown/CN=T-Engine Misc Client" -alfrescoformat $ALFRESCO_FORMAT
bash ${SCRIPT_DIR}/../run_additional.sh -servicename tengineMisc -alias tengineMisc_server -role server -rootcapass kT9X6oe68t -keystoretype JCEKS -keystorepass kT9X6oe68t -truststoretype JCEKS -truststorepass kT9X6oe68t -certdname "/C=GB/ST=UK/L=Maidenhead/O=Alfresco Software Ltd./OU=Unknown/CN=T-Engine Misc Server" -servername localhost -alfrescoformat $ALFRESCO_FORMAT

#Elasticsearch
bash ${SCRIPT_DIR}/../run_additional.sh -servicename elasticsearch -alias elasticsearch_client -role client -rootcapass kT9X6oe68t -keystoretype JKS -keystorepass kT9X6oe68t -truststoretype JKS -truststorepass kT9X6oe68t -certdname "/C=GB/ST=UK/L=Maidenhead/O=Alfresco Software Ltd./OU=Unknown/CN=Elasticsearch Client" -alfrescoformat $ALFRESCO_FORMAT
bash ${SCRIPT_DIR}/../run_additional.sh -servicename elasticsearch -alias elasticsearch_server -role server -rootcapass kT9X6oe68t -keystoretype JKS -keystorepass kT9X6oe68t -truststoretype JKS -truststorepass kT9X6oe68t -certdname "/C=GB/ST=UK/L=Maidenhead/O=Alfresco Software Ltd./OU=Unknown/CN=Elasticsearch Server" -servername localhost,elasticsearch -alfrescoformat $ALFRESCO_FORMAT
#Live Indexing
bash ${SCRIPT_DIR}/../run_additional.sh -servicename liveIndexing -alias liveIndexing_client -role client -rootcapass kT9X6oe68t -keystoretype JCEKS -keystorepass kT9X6oe68t -truststoretype JCEKS -truststorepass kT9X6oe68t -certdname "/C=GB/ST=UK/L=Maidenhead/O=Alfresco Software Ltd./OU=Unknown/CN=Live Indexing Client" -alfrescoformat $ALFRESCO_FORMAT
bash ${SCRIPT_DIR}/../run_additional.sh -servicename liveIndexing -alias liveIndexing_server -role server -rootcapass kT9X6oe68t -keystoretype JCEKS -keystorepass kT9X6oe68t -truststoretype JCEKS -truststorepass kT9X6oe68t -certdname "/C=GB/ST=UK/L=Maidenhead/O=Alfresco Software Ltd./OU=Unknown/CN=Live Indexing Server" -servername localhost,live-indexing -alfrescoformat $ALFRESCO_FORMAT
#Live Reindexing
bash ${SCRIPT_DIR}/../run_additional.sh -servicename liveReindexing -alias liveReindexing_client -role client -rootcapass kT9X6oe68t -keystoretype JCEKS -keystorepass kT9X6oe68t -truststoretype JCEKS -truststorepass kT9X6oe68t -certdname "/C=GB/ST=UK/L=Maidenhead/O=Alfresco Software Ltd./OU=Unknown/CN=Live Reindexing Client" -alfrescoformat $ALFRESCO_FORMAT
bash ${SCRIPT_DIR}/../run_additional.sh -servicename liveReindexing -alias liveReindexing_server -role server -rootcapass kT9X6oe68t -keystoretype JCEKS -keystorepass kT9X6oe68t -truststoretype JCEKS -truststorepass kT9X6oe68t -certdname "/C=GB/ST=UK/L=Maidenhead/O=Alfresco Software Ltd./OU=Unknown/CN=Live Reindexing Server" -servername localhost,live-reindexing -alfrescoformat $ALFRESCO_FORMAT

#Custom T-Engine
bash ${SCRIPT_DIR}/../run_additional.sh -servicename tengineCustom -alias tengineCustom_client -role client -rootcapass kT9X6oe68t -keystoretype JCEKS -keystorepass kT9X6oe68t -truststoretype JCEKS -truststorepass kT9X6oe68t -certdname "/C=GB/ST=UK/L=Maidenhead/O=Alfresco Software Ltd./OU=Unknown/CN=T-Engine Custom Client" -alfrescoformat $ALFRESCO_FORMAT
bash ${SCRIPT_DIR}/../run_additional.sh -servicename tengineCustom -alias tengineCustom_server -role server -rootcapass kT9X6oe68t -keystoretype JCEKS -keystorepass kT9X6oe68t -truststoretype JCEKS -truststorepass kT9X6oe68t -certdname "/C=GB/ST=UK/L=Maidenhead/O=Alfresco Software Ltd./OU=Unknown/CN=T-Engine Custom Server" -servername localhost,additional -alfrescoformat $ALFRESCO_FORMAT
