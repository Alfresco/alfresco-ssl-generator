@ECHO OFF

rd /s /q ca
rd /s /q certificates
rd /s /q keystores

REM SETTINGS
REM Alfresco Format: "classic" / "current" is supported only from 7.0
SET ALFRESCO_FORMAT=current

REM CA, Repository, Solr, Zeppelin
call run.cmd -alfrescoversion community -keystoretype JCEKS -truststoretype JCEKS -keystorepass kT9X6oe68t -truststorepass kT9X6oe68t -encstorepass mp6yc0UD9e -encmetadatapass oKIWzVdEdA -alfrescoformat %ALFRESCO_FORMAT% -cavalidityduration 1

REM Shared file store
call run_additional.cmd -servicename sharedFileStore -rootcapass kT9X6oe68t -keystoretype JCEKS -keystorepass kT9X6oe68t -truststoretype JCEKS -truststorepass kT9X6oe68t -certdname "/C=GB/ST=UK/L=Maidenhead/O=Alfresco Software Ltd./OU=Unknown/CN=Shared File Store" -servername localhost -alfrescoformat %ALFRESCO_FORMAT%
REM Transform Router
call run_additional.cmd -servicename transformRouter -rootcapass kT9X6oe68t -keystoretype JCEKS -keystorepass kT9X6oe68t -truststoretype JCEKS -truststorepass kT9X6oe68t -certdname "/C=GB/ST=UK/L=Maidenhead/O=Alfresco Software Ltd./OU=Unknown/CN=Transform Router" -servername localhost -alfrescoformat %ALFRESCO_FORMAT%
REM T-Engine AIO
call run_additional.cmd -servicename tengineAIO -rootcapass kT9X6oe68t -keystoretype JCEKS -keystorepass kT9X6oe68t -truststoretype JCEKS -truststorepass kT9X6oe68t -certdname "/C=GB/ST=UK/L=Maidenhead/O=Alfresco Software Ltd./OU=Unknown/CN=T-Engine AIO" -servername localhost -alfrescoformat %ALFRESCO_FORMAT%
REM T-Engine Imagemagick
call run_additional.cmd -servicename tengineImageMagick -rootcapass kT9X6oe68t -keystoretype JCEKS -keystorepass kT9X6oe68t -truststoretype JCEKS -truststorepass kT9X6oe68t -certdname "/C=GB/ST=UK/L=Maidenhead/O=Alfresco Software Ltd./OU=Unknown/CN=T-Engine ImageMagick" -servername localhost -alfrescoformat %ALFRESCO_FORMAT%
REM T-Engine Libreoffice
call run_additional.cmd -servicename tengineLibreOffice -rootcapass kT9X6oe68t -keystoretype JCEKS -keystorepass kT9X6oe68t -truststoretype JCEKS -truststorepass kT9X6oe68t -certdname "/C=GB/ST=UK/L=Maidenhead/O=Alfresco Software Ltd./OU=Unknown/CN=T-Engine LibreOffice" -servername localhost -alfrescoformat %ALFRESCO_FORMAT%
REM T-Engine Pdfrenderer
call run_additional.cmd -servicename tenginePdfRenderer -rootcapass kT9X6oe68t -keystoretype JCEKS -keystorepass kT9X6oe68t -truststoretype JCEKS -truststorepass kT9X6oe68t -certdname "/C=GB/ST=UK/L=Maidenhead/O=Alfresco Software Ltd./OU=Unknown/CN=T-Engine PdfRenderer" -servername localhost -alfrescoformat %ALFRESCO_FORMAT%
REM T-Engine Tika
call run_additional.cmd -servicename tengineTika -rootcapass kT9X6oe68t -keystoretype JCEKS -keystorepass kT9X6oe68t -truststoretype JCEKS -truststorepass kT9X6oe68t -certdname "/C=GB/ST=UK/L=Maidenhead/O=Alfresco Software Ltd./OU=Unknown/CN=T-Engine Tika" -servername localhost -alfrescoformat %ALFRESCO_FORMAT%
REM T-Engine Misc
call run_additional.cmd -servicename tengineMisc -rootcapass kT9X6oe68t -keystoretype JCEKS -keystorepass kT9X6oe68t -truststoretype JCEKS -truststorepass kT9X6oe68t -certdname "/C=GB/ST=UK/L=Maidenhead/O=Alfresco Software Ltd./OU=Unknown/CN=T-Engine Misc" -servername localhost -alfrescoformat %ALFRESCO_FORMAT%

REM Elasticsearch
call run_additional.cmd -servicename elasticsearch -rootcapass kT9X6oe68t -keystoretype JKS -keystorepass kT9X6oe68t -truststoretype JKS -truststorepass kT9X6oe68t -certdname "/C=GB/ST=UK/L=Maidenhead/O=Alfresco Software Ltd./OU=Unknown/CN=Elasticsearch" -servername "localhost,elasticsearch" -alfrescoformat %ALFRESCO_FORMAT%
REM Live Indexing
call run_additional.cmd -servicename liveIndexing -rootcapass kT9X6oe68t -keystoretype JCEKS -keystorepass kT9X6oe68t -truststoretype JCEKS -truststorepass kT9X6oe68t -certdname "/C=GB/ST=UK/L=Maidenhead/O=Alfresco Software Ltd./OU=Unknown/CN=Live Indexing" -servername "localhost,live-indexing" -alfrescoformat %ALFRESCO_FORMAT%
REM Live Reindexing
call run_additional.cmd -servicename liveReindexing -rootcapass kT9X6oe68t -keystoretype JCEKS -keystorepass kT9X6oe68t -truststoretype JCEKS -truststorepass kT9X6oe68t -certdname "/C=GB/ST=UK/L=Maidenhead/O=Alfresco Software Ltd./OU=Unknown/CN=Live Reindexing" -servername "localhost,live-reindexing" -alfrescoformat %ALFRESCO_FORMAT%

REM Custom T-Engine
call run_additional.cmd -servicename tengineCustom -rootcapass kT9X6oe68t -keystoretype JCEKS -keystorepass kT9X6oe68t -truststoretype JCEKS -truststorepass kT9X6oe68t -certdname "/C=GB/ST=UK/L=Maidenhead/O=Alfresco Software Ltd./OU=Unknown/CN=T-Engine Custom" -servername "localhost,additional" -alfrescoformat %ALFRESCO_FORMAT%
