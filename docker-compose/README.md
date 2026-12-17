# Docker Compose samples for Alfresco SSL/TLS with custom certificates

These samples show how to use the *Alfresco Base SSL* image to create the keystores and truststores for mutual TLS (mTLS) between the Alfresco Repository and SOLR.

* `community`: ACS 26.3 Community with Search Services 2.0. The image tags come from the official ACS 26.3 Docker Compose files ([Alfresco/acs-deployment](https://github.com/Alfresco/acs-deployment/tree/master/docker-compose)).
* `enterprise`: an older ACS Enterprise sample with Insight Engine and Zeppelin. It has not been updated to ACS 26.3.

## Running the community sample

```
$ cd docker-compose/community
$ docker compose up --build
```

The `ssl` service builds the *Alfresco Base SSL* image from the root folder of this repository. It writes the stores to the `keystores` folder and stops. The other services start after it.

| Service | URL |
|-|-|
| Repository | http://localhost:8082/alfresco |
| Share | http://localhost:8080/share |
| SOLR Web Console | https://localhost:8083/solr, with the `keystores/client/browser.p12` certificate installed in the browser |

The Repository listens on port 8443 for SOLR. This port accepts only TLS 1.3 and requires a client certificate signed by the generated CA.

## Environment variables

The `.env` file in each sample folder holds the image tags and the SSL settings. The community sample uses:

```
ALFRESCO_TAG=26.3.0
SHARE_TAG=26.3.0
POSTGRES_TAG=17.9
SEARCH_TAG=2.0.24
ACTIVE_MQ_TAG=6.2.9-jre17-rockylinux8
TRANSFORM_CORE_AIO_TAG=5.5.0

# SSL Env Variables
ALFRESCO_VERSION=community
KEYSTORE_TYPE=JCEKS
TRUSTSTORE_TYPE=JCEKS
KEYSTORE_PASS=keystore
TRUSTSTORE_PASS=truststore
ENC_STORE_PASS=encryption
```

Change the three passwords before you use the sample for anything other than a test. The same values go to the `ssl` service, which creates the stores, and to the Repository and SOLR, which read them.

* `KEYSTORE_PASS` and `KEYSTORE_TYPE`: the keystores with the private keys of the Repository (`ssl.keystore`) and SOLR (`ssl-repo-client.keystore`).
* `TRUSTSTORE_PASS` and `TRUSTSTORE_TYPE`: the truststores with the CA certificate (`ssl.truststore`, `ssl-repo-client.truststore`).
* `ENC_STORE_PASS`: the metadata encryption keystore (`keystore`, AES-256, PKCS12). A PKCS12 store uses the same password for the store and for the key.

## Mounted volumes

```
ssl:
    volumes:
        - ./keystores:/tmp/keystores

alfresco:
    volumes:
        - ./keystores/alfresco:/usr/local/tomcat/keystore

solr6:
    volumes:
        - ./keystores/solr:/opt/alfresco-search-services/keystore
```

The `ssl` service creates the `keystores` folder only when it is empty, so restarts keep the same stores. To create new stores, stop the services, remove the `keystores` folder, and start again. Do not remove the metadata encryption keystore (`keystores/alfresco/keystore`) of an installation that has data: the Repository needs it to read data that is already encrypted.

## Custom Dockerfiles

**Alfresco Dockerfile**

Adds the Tomcat connector on port 8443 for SOLR: TLS 1.3 only, a client certificate is required, and the keystore and truststore come from `/usr/local/tomcat/keystore`. The store passwords and types are build arguments. The Repository reads the stores and the metadata encryption keystore through `JAVA_OPTS` in `docker-compose.yml`.

**SOLR Dockerfile**

Sets the mTLS properties in `solrcore.properties` of the rerank template, which is used to create the `alfresco` and `archive` cores. The store passwords come from `SOLR_OPTS` in `docker-compose.yml`, so no password files are needed.

The passwords are not in `JAVA_TOOL_OPTIONS`, because the JVM prints the value of `JAVA_TOOL_OPTIONS` to the log at startup. They are still visible in the process list and in `docker inspect`.
