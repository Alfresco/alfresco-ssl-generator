# Same operating system and Java version as the ACS 26.3 images (Rocky Linux 9, Java 21)
FROM alfresco/alfresco-base-java:jre21-rockylinux9

MAINTAINER "Angel Borroy" <angel.borroy@alfresco.com>

LABEL org.label-schema.schema-version="1.0" \
    org.label-schema.name="Alfresco Base SSL" \
    org.label-schema.vendor="Alfresco"

# Install openssl tool (keytool comes with the Java runtime of the base image, in /usr/bin)
RUN dnf -y update --security && \
    dnf -y install openssl && \
    dnf clean all

# run.sh writes ca, certificates and keystores in the working folder
WORKDIR /

# Copy OpenSSL configuration and generator scripts
COPY ["ssl-tool/openssl.cnf", "ssl-tool/run.sh", "ssl-tool/utils.sh", "./"]

# Allow script to be executed
RUN chmod +x ./run.sh

# Default values for env variables
ENV ALFRESCO_VERSION=enterprise \
    KEYSTORE_TYPE=JCEKS \
    TRUSTSTORE_TYPE=JCEKS \
    CA_CERT_DNAME="/C=GB/ST=UK/L=Maidenhead/O=Alfresco Software Ltd./OU=Unknown/CN=Custom Alfresco CA" \
    REPO_CERT_DNAME="/C=GB/ST=UK/L=Maidenhead/O=Alfresco Software Ltd./OU=Unknown/CN=Custom Alfresco Repository" \
    SOLR_CERT_DNAME="/C=GB/ST=UK/L=Maidenhead/O=Alfresco Software Ltd./OU=Unknown/CN=Custom Alfresco Repository Client" \
    BROWSER_CERT_DNAME="/C=GB/ST=UK/L=Maidenhead/O=Alfresco Software Ltd./OU=Unknown/CN=Custom Browser Client" \
    CA_SERVER_NAME=localhost \
    ALFRESCO_SERVER_NAME=localhost \
    SOLR_SERVER_NAME=localhost \
    ALFRESCO_FORMAT=current \
    CA_VALIDITY_DURATION=1825 \
    CERT_VALIDITY_DURATION=730

# Exposing working folders:
# - keystores folder, where generated keystores, truststores and password files are produced
# - ca is the OpenSSL CA folder, where CA internal files are produced
# - certificates folder, that includes private and public keys generated
VOLUME ["/tmp/keystores", "/tmp/ca", "/tmp/certificates"]

# Generating keystores, truststores and password files.
# Generation is skipped when /tmp/keystores or /keystores is not empty, so both can be mounted.
# run.sh runs as root, so the copied files get the owner and group of each mounted folder.
# Without this, the host user cannot read the passwords file, which has mode 600.
# A failed chown (for example on NFS with root_squash) only prints a warning, so the container still succeeds.
CMD ["sh", "-c", "if [ -n \"$(ls -A /tmp/keystores)\" ] || [ -n \"$(ls -A /keystores 2>/dev/null)\" ]; then echo \"Keystores folder is populated. Skipping generation...\"; else \
./run.sh \
-alfrescoversion $ALFRESCO_VERSION \
${KEY_ALG:+-keyalg $KEY_ALG} \
${KEY_SIZE:+-keysize $KEY_SIZE} \
-keystoretype $KEYSTORE_TYPE \
-truststoretype $TRUSTSTORE_TYPE \
${KEYSTORE_PASS:+-keystorepass $KEYSTORE_PASS} \
${TRUSTSTORE_PASS:+-truststorepass $TRUSTSTORE_PASS} \
${ENC_STORE_PASS:+-encstorepass $ENC_STORE_PASS} \
${ENC_METADATA_PASS:+-encmetadatapass $ENC_METADATA_PASS} \
-cacertdname \"$CA_CERT_DNAME\" \
-repocertdname \"$REPO_CERT_DNAME\" \
-solrcertdname \"$SOLR_CERT_DNAME\" \
-browsercertdname \"$BROWSER_CERT_DNAME\" \
-caservername \"$CA_SERVER_NAME\" \
-alfrescoservername \"$ALFRESCO_SERVER_NAME\" \
-solrservername \"$SOLR_SERVER_NAME\" \
-alfrescoformat \"$ALFRESCO_FORMAT\" \
-cavalidityduration $CA_VALIDITY_DURATION \
-certvalidityduration $CERT_VALIDITY_DURATION \
${ENC_KEY_ALGORITHM:+-enckeyalg $ENC_KEY_ALGORITHM} \
&& cp -r /keystores /tmp/ \
&& cp -r /ca /tmp/ \
&& cp -r /certificates /tmp/ \
&& for DIR in /keystores /ca /certificates /tmp/keystores /tmp/ca /tmp/certificates; do chown -R --reference=$DIR $DIR || echo \"Warning: cannot change the owner of $DIR\"; done; fi"]
