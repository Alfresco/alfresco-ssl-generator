ARG ALFRESCO_TAG
FROM alfresco/alfresco-content-repository-community:${ALFRESCO_TAG}

ARG TOMCAT_DIR=/usr/local/tomcat

# Add the mTLS connector for Solr on port 8443: TLS 1.3 only, a client certificate is required.
# The stores are mounted in /usr/local/tomcat/keystore.
# Tomcat replaces ${...} in server.xml with the Java system properties from JAVA_OPTS at startup,
# so the passwords are not stored in the image and need no escaping here.
USER root
RUN sed -i "s/\
[[:space:]]\+<\/Engine>/\n\
        <\/Engine>\n\
        <Connector port=\"8443\" protocol=\"org.apache.coyote.http11.Http11NioProtocol\"\n\
            connectionTimeout=\"20000\" maxThreads=\"150\"\n\
            SSLEnabled=\"true\" scheme=\"https\" secure=\"true\"\n\
            defaultSSLHostConfigName=\"localhost\">\n\
                <SSLHostConfig hostName=\"localhost\" protocols=\"TLSv1.3\"\n\
                    certificateVerification=\"required\"\n\
                    truststoreFile=\"\/usr\/local\/tomcat\/keystore\/ssl.truststore\"\n\
                    truststorePassword=\"\${ssl-truststore.password}\" truststoreType=\"\${encryption.ssl.truststore.type}\">\n\
                    <Certificate certificateKeystoreFile=\"\/usr\/local\/tomcat\/keystore\/ssl.keystore\"\n\
                       certificateKeyAlias=\"ssl.repo\"\n\
                       certificateKeystorePassword=\"\${ssl-keystore.password}\" certificateKeystoreType=\"\${encryption.ssl.keystore.type}\"\/>\n\
                <\/SSLHostConfig>\n\
        <\/Connector>/g" ${TOMCAT_DIR}/conf/server.xml
USER alfresco
