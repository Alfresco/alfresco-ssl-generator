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
COPY ["ssl-tool/openssl.cnf", "ssl-tool/run.sh", "ssl-tool/utils.sh", "docker/generate-stores.sh", "./"]

# Allow scripts to be executed
RUN chmod +x ./run.sh ./generate-stores.sh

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
# Generation is skipped when /tmp/keystores, or a mounted /keystores, is not empty.
CMD ["./generate-stores.sh"]
