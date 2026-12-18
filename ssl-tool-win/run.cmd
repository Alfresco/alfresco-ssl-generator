@ECHO OFF
REM Keep the passwords and other variables of this script out of the calling cmd session
SETLOCAL

REM This script generates certificates for Repository and SOLR TLS/SSL Mutual Auth Communication:
REM
REM * CA Entity to issue all required certificates (alias alfresco.ca)
REM * Server Certificate for Alfresco (alias ssl.repo)
REM * Server Certificate for SOLR (alias ssl.repo.client)
REM
REM "openssl.cnf" file is provided for CA Configuration.
REM
REM Once this script has been executed successfully, following resources are generated in %KEYSTORES_DIR% folder:
REM
REM .
REM ├── alfresco
REM │   ├── keystore
REM │   ├── keystore-passwords.properties
REM │   ├── ssl-keystore-passwords.properties
REM │   ├── ssl-truststore-passwords.properties
REM │   ├── ssl.keystore
REM │   └── ssl.truststore
REM ├── client
REM │   └── browser.p12
REM ├── solr
REM │   ├── ssl-keystore-passwords.properties
REM │   ├── ssl-truststore-passwords.properties
REM │   ├── ssl.repo.client.keystore
REM │   └── ssl.repo.client.truststore
REM └── zeppelin
REM     ├── ssl.repo.client.keystore
REM     └── ssl.repo.client.truststore
REM
REM When using "current" Alfresco format (available from ACS 7.0), following resources are generated in %KEYSTORES_DIR%
REM
REM .
REM ├── alfresco
REM │   ├── keystore
REM │   ├── ssl.keystore
REM │   └── ssl.truststore
REM ├── client
REM │   └── browser.p12
REM ├── solr
REM │   ├── ssl-repo-client.keystore
REM │   └── ssl-repo-client.truststore
REM └── zeppelin
REM     ├── ssl-repo-client.keystore
REM     └── ssl-repo-client.truststore
REM
REM "alfresco" files must be copied to "alfresco/keystore" folder
REM "solr" files must be copied to "solr6/keystore"
REM "zeppelin" files must be copied to "zeppelin/keystore"
REM "client" files can be used from a browser to access the server using HTTPS in port 8443

REM ----------
REM PARAMETERS
REM ----------

REM Version of Alfresco: enterprise, community
SET ALFRESCO_VERSION=enterprise

REM Using "current" format by default (only available from ACS 7.0+)
SET ALFRESCO_FORMAT=current

REM Distinguished name of the CA
SET CA_DNAME=/C=GB/ST=UK/L=Maidenhead/O=Alfresco Software Ltd./OU=Unknown/CN=Custom Alfresco CA
REM Distinguished name of the Server Certificate for Alfresco
SET REPO_CERT_DNAME=/C=GB/ST=UK/L=Maidenhead/O=Alfresco Software Ltd./OU=Unknown/CN=Custom Alfresco Repository
REM Distinguished name of the Server Certificate for SOLR
SET SOLR_CLIENT_CERT_DNAME=/C=GB/ST=UK/L=Maidenhead/O=Alfresco Software Ltd./OU=Unknown/CN=Custom Alfresco Repository Client
REM Distinguished name of the Browser Certificate for SOLR
SET BROWSER_CLIENT_CERT_DNAME=/C=GB/ST=UK/L=Maidenhead/O=Alfresco Software Ltd./OU=Unknown/CN=Custom Browser Client

REM Alfresco and SOLR server names, to be used as Alternative Name in the certificates
SET CA_SERVER_NAME=localhost
SET ALFRESCO_SERVER_NAME=localhost
SET SOLR_SERVER_NAME=localhost

REM Key algorithm for new keys: ec for ECDSA P-384, or rsa.
REM When not set: ec, or rsa when KEY_SIZE is set
SET KEY_ALG=
REM RSA key length (3072, 4096), at least 3072, by default 3072. Used only for RSA keys
SET KEY_SIZE=

REM Keystore format (PKCS12, JKS, JCEKS)
SET KEYSTORE_TYPE=JCEKS
REM Truststore format (JKS, JCEKS)
SET TRUSTSTORE_TYPE=JCEKS

REM Password for every keystore and private key. A random one is generated when not set
SET KEYSTORE_PASS=
REM Password for every truststore. A random one is generated when not set
SET TRUSTSTORE_PASS=
REM Encryption secret key passwords. Random ones are generated when not set
SET ENC_STORE_PASS=
SET ENC_METADATA_PASS=
REM File that receives the generated passwords
SET GENERATED_PASSWORDS_FILE=passwords.properties

REM Root CA validity in days, 5 years
SET CA_VALIDITY_DURATION=1825
REM Validity of the certificates in days
SET CERT_VALIDITY_DURATION=730

REM Metadata encryption key algorithm: AES for AES-256, or DESede.
REM When not set: AES for "current" format, DESede for "classic" format
SET ENC_KEY_ALGORITHM=

REM Parse params from command line
:loop
IF NOT "%1"=="" (
  IF "%1"=="-alfrescoversion" (
    SHIFT
    SET ALFRESCO_VERSION=%2
    SHIFT
    GOTO loop
  )
  REM ec for ECDSA P-384, the default, or rsa
  IF "%1"=="-keyalg" (
    SHIFT
    SET KEY_ALG=%~2
    SHIFT
    GOTO loop
  )
  IF "%1"=="-keysize" (
    SHIFT
    SET KEY_SIZE=%2
    SHIFT
    GOTO loop
  )
  IF "%1"=="-keystoretype" (
    SHIFT
    SET KEYSTORE_TYPE=%2
    SHIFT
    GOTO loop
  )
  IF "%1"=="-truststoretype" (
    SHIFT
    SET TRUSTSTORE_TYPE=%2
    SHIFT
    GOTO loop
  )
  IF "%1"=="-keystorepass" (
    SHIFT
    SET KEYSTORE_PASS=%2
    SHIFT
    GOTO loop
  )
  IF "%1"=="-truststorepass" (
    SHIFT
    SET TRUSTSTORE_PASS=%2
    SHIFT
    GOTO loop
  )
  IF "%1"=="-encstorepass" (
    SHIFT
    SET ENC_STORE_PASS=%2
    SHIFT
    GOTO loop
  )
  IF "%1"=="-encmetadatapass" (
    SHIFT
    SET ENC_METADATA_PASS=%2
    SHIFT
    GOTO loop
  )
  IF "%1"=="-cacertdname" (
    SHIFT
    SET CA_DNAME=%~2
    SHIFT
    GOTO loop
  )
  IF "%1"=="-repocertdname" (
    SHIFT
    SET REPO_CERT_DNAME=%~2
    SHIFT
    GOTO loop
  )
  IF "%1"=="-solrcertdname" (
    SHIFT
    SET SOLR_CLIENT_CERT_DNAME=%~2
    SHIFT
    GOTO loop
  )
  IF "%1"=="-browsercertdname" (
    SHIFT
    SET BROWSER_CLIENT_CERT_DNAME=%~2
    SHIFT
    GOTO loop
  )
  IF "%1"=="-caservername" (
    SHIFT
    SET CA_SERVER_NAME=%~2
    SHIFT
    GOTO loop
  )
  IF "%1"=="-alfrescoservername" (
    SHIFT
    SET ALFRESCO_SERVER_NAME=%~2
    SHIFT
    GOTO loop
  )
  IF "%1"=="-solrservername" (
    SHIFT
    SET SOLR_SERVER_NAME=%~2
    SHIFT
    GOTO loop
  )
  IF "%1"=="-alfrescoformat" (
    SHIFT
    SET ALFRESCO_FORMAT=%~2
    SHIFT
    GOTO loop
  )
  REM Metadata encryption key algorithm: AES, the default, or DESede
  IF "%1"=="-enckeyalg" (
    SHIFT
    SET ENC_KEY_ALGORITHM=%~2
    SHIFT
    GOTO loop
  )
  IF "%1"=="-cavalidityduration" (
    SHIFT
    SET CA_VALIDITY_DURATION=%~2
    SHIFT
    GOTO loop
  )
  REM Validity of the certificates signed by the Root CA, in days
  IF "%1"=="-certvalidityduration" (
    SHIFT
    SET CERT_VALIDITY_DURATION=%~2
    SHIFT
    GOTO loop
  )
  ECHO "An invalid parameter was received: %1"
  EXIT /b 1
)

CALL ./utils_key_algorithm.cmd
IF ERRORLEVEL 1 EXIT /b 1

ECHO %CA_VALIDITY_DURATION%| findstr /R "^[1-9][0-9]*$" >nul
IF ERRORLEVEL 1 (
  ECHO Validity of the Root CA must be at least 1 day
  EXIT /b 1
)
ECHO %CERT_VALIDITY_DURATION%| findstr /R "^[1-9][0-9]*$" >nul
IF ERRORLEVEL 1 (
  ECHO Validity of the certificates must be at least 1 day
  EXIT /b 1
)
REM SET /A uses 32-bit integers: more than 24855 days in seconds does not fit
ECHO %CERT_VALIDITY_DURATION%| findstr /R "^[0-9][0-9][0-9][0-9][0-9][0-9]" >nul
IF NOT ERRORLEVEL 1 GOTO :validityTooLong
IF %CERT_VALIDITY_DURATION% GTR 24855 GOTO :validityTooLong

REM Folder where keystores, truststores and cerfiticates are generated
SET KEYSTORES_DIR=keystores
SET ALFRESCO_KEYSTORES_DIR=keystores\alfresco
SET SOLR_KEYSTORES_DIR=keystores\solr
SET ZEPPELIN_KEYSTORES_DIR=keystores\zeppelin
SET CLIENT_KEYSTORES_DIR=keystores\client
SET CERTIFICATES_DIR=certificates

REM Encryption keystore format: PKCS12 (default for "current"), JCEKS (default for "classic")
IF "%ALFRESCO_FORMAT%" == "current" (
  SET ENC_STORE_TYPE=PKCS12
) ELSE (
  SET ENC_STORE_TYPE=JCEKS
)

REM Key algorithm: AES-256 for "current", DESede for "classic", unless -enckeyalg is given
IF NOT DEFINED ENC_KEY_ALGORITHM (
  IF "%ALFRESCO_FORMAT%" == "current" (
    SET ENC_KEY_ALGORITHM=AES
  ) ELSE (
    SET ENC_KEY_ALGORITHM=DESede
  )
)
IF /I "%ENC_KEY_ALGORITHM%" == "AES" SET ENC_KEY_ALGORITHM=AES
IF /I "%ENC_KEY_ALGORITHM%" == "DESede" SET ENC_KEY_ALGORITHM=DESede
IF "%ENC_KEY_ALGORITHM%" == "AES" (
  SET ENC_KEY_ALG=-keyalg AES -keysize 256
) ELSE IF "%ENC_KEY_ALGORITHM%" == "DESede" (
  ECHO Warning: DESede, Triple DES, is deprecated. Use it only for ACS versions before 7.0, or to match the metadata encryption key of an existing installation.
  ECHO For an AES-256 key use -enckeyalg AES, and set encryption.keyAlgorithm=AES and encryption.cipherAlgorithm=AES/CBC/PKCS5Padding in the Repository.
  SET ENC_KEY_ALG=-keyalg DESede
) ELSE (
  ECHO Unsupported encryption key algorithm %ENC_KEY_ALGORITHM%, valid values are AES/DESede
  EXIT /b 1
)

REM If target folder for Keystores is not empty, skip generation
IF EXIST "%KEYSTORES_DIR%" (
  ECHO "Keystores folder is not empty, skipping generation process..."
  EXIT /b
)

REM Remove previous working directories and certificates
IF EXIST "ca" (
    del /q ca\*
)

IF NOT EXIST "%KEYSTORES_DIR%" (
  mkdir %KEYSTORES_DIR%
) ELSE (
  del /q %KEYSTORES_DIR%/*
)

REM Create the passwords file, readable only by the current user, before any password is written to it
SET PASSWORDS_NEEDED=
IF NOT DEFINED KEYSTORE_PASS SET PASSWORDS_NEEDED=true
IF NOT DEFINED TRUSTSTORE_PASS SET PASSWORDS_NEEDED=true
IF NOT DEFINED ENC_STORE_PASS SET PASSWORDS_NEEDED=true
IF NOT "%ALFRESCO_FORMAT%" == "current" IF NOT DEFINED ENC_METADATA_PASS SET PASSWORDS_NEEDED=true
IF DEFINED PASSWORDS_NEEDED CALL :createPasswordsFile

REM Generate a random password for each password that is not set
IF NOT DEFINED KEYSTORE_PASS CALL :generatePassword KEYSTORE_PASS keystore.password
IF NOT DEFINED TRUSTSTORE_PASS CALL :generatePassword TRUSTSTORE_PASS truststore.password
SET ENC_STORE_PASS_GENERATED=
IF NOT DEFINED ENC_STORE_PASS SET ENC_STORE_PASS_GENERATED=true
IF NOT DEFINED ENC_STORE_PASS CALL :generatePassword ENC_STORE_PASS encryption.keystore.password
REM The "current" metadata keystore is PKCS12, where keytool uses the store password for the key too
IF "%ALFRESCO_FORMAT%" == "current" CALL :useStorePasswordForMetadata
IF NOT DEFINED ENC_METADATA_PASS CALL :generatePassword ENC_METADATA_PASS encryption.metadata.password

REM Create folders for truststores, keystores and certificates
IF NOT EXIST "%ALFRESCO_KEYSTORES_DIR%" (
  mkdir %ALFRESCO_KEYSTORES_DIR%
) ELSE (
  del /q %ALFRESCO_KEYSTORES_DIR%/*
)

IF NOT EXIST "%SOLR_KEYSTORES_DIR%" (
  mkdir %SOLR_KEYSTORES_DIR%
) ELSE (
  del /q %SOLR_KEYSTORES_DIR%/*
)

IF "%ALFRESCO_VERSION%" == "enterprise" (
  IF NOT EXIST "%ZEPPELIN_KEYSTORES_DIR%" (
    mkdir %ZEPPELIN_KEYSTORES_DIR%
  ) ELSE (
    del /q %ZEPPELIN_KEYSTORES_DIR%/*
  )
)

IF NOT EXIST "%CLIENT_KEYSTORES_DIR%" (
  mkdir %CLIENT_KEYSTORES_DIR%
) ELSE (
  del /q %CLIENT_KEYSTORES_DIR%/*
)

IF NOT EXIST "%CERTIFICATES_DIR%" (
  mkdir %CERTIFICATES_DIR%
) ELSE (
  del /q %CERTIFICATES_DIR%/*
)

REM ------------
REM CA
REM ------------

REM Generate a new CA Entity
IF NOT EXIST "ca" (
    mkdir ca
)

mkdir ca\certs ca\crl ca\newcerts ca\private
TYPE nul > ca\index.txt
ECHO 1000 > ca\serial

CALL ./utils_key_algorithm.cmd -createparameters
IF ERRORLEVEL 1 EXIT /b 1

IF "%KEY_ALG%"=="ec" (
  openssl genpkey -paramfile "%EC_PARAM_FILE%" -aes256 -pass pass:%KEYSTORE_PASS% -out ca\private\ca.key.pem
) ELSE (
  openssl genrsa -aes256 -passout pass:%KEYSTORE_PASS% -out ca\private\ca.key.pem %KEY_SIZE%
)

CALL :subjectAlternativeNames %CA_SERVER_NAME%
openssl req -config openssl.cnf ^
      -key ca\private\ca.key.pem ^
      -new -x509 -days %CA_VALIDITY_DURATION% -sha384 -extensions v3_ca ^
      -out ca\certs\ca.cert.pem ^
      -subj "%CA_DNAME%" ^
      -passin pass:%KEYSTORE_PASS%

SET /A CERT_VALIDITY_SECONDS=%CERT_VALIDITY_DURATION%*86400
openssl x509 -noout -in ca\certs\ca.cert.pem >nul 2>&1
IF ERRORLEVEL 1 (
  ECHO Warning: cannot read the CA certificate ca\certs\ca.cert.pem, so its expiry date is not checked.
) ELSE (
  openssl x509 -checkend %CERT_VALIDITY_SECONDS% -noout -in ca\certs\ca.cert.pem >nul || ECHO Warning: the certificates are valid for %CERT_VALIDITY_DURATION% days, but the CA certificate expires earlier.
)

REM Generate Server Certificate for Alfresco (issued by just generated CA)
CALL :subjectAlternativeNames %ALFRESCO_SERVER_NAME%
openssl req %NEW_KEY_ARGS% -nodes -out %CERTIFICATES_DIR%\repository.csr ^
-keyout %CERTIFICATES_DIR%\repository.key -subj "%REPO_CERT_DNAME%"

openssl ca -config openssl.cnf -extensions clientServer_cert%EXT_SUFFIX% -days %CERT_VALIDITY_DURATION% -passin pass:%KEYSTORE_PASS% -batch -notext ^
-in %CERTIFICATES_DIR%\repository.csr -out %CERTIFICATES_DIR%\repository.cer

openssl pkcs12 -export -out %CERTIFICATES_DIR%/repository.p12 -inkey %CERTIFICATES_DIR%\repository.key ^
-in %CERTIFICATES_DIR%\repository.cer -password pass:%KEYSTORE_PASS% -certfile ca\certs\ca.cert.pem

REM Server Certificate for SOLR (issued by just generated CA)
CALL :subjectAlternativeNames %SOLR_SERVER_NAME%
openssl req %NEW_KEY_ARGS% -nodes -out %CERTIFICATES_DIR%\solr.csr ^
-keyout %CERTIFICATES_DIR%\solr.key -subj "%SOLR_CLIENT_CERT_DNAME%"

openssl ca -config openssl.cnf -extensions clientServer_cert%EXT_SUFFIX% -days %CERT_VALIDITY_DURATION% -passin pass:%KEYSTORE_PASS% -batch -notext ^
-in %CERTIFICATES_DIR%\solr.csr -out %CERTIFICATES_DIR%\solr.cer

openssl pkcs12 -export -out %CERTIFICATES_DIR%\solr.p12 -inkey %CERTIFICATES_DIR%\solr.key ^
-in %CERTIFICATES_DIR%\solr.cer -password pass:%KEYSTORE_PASS% -certfile ca\certs\ca.cert.pem

REM Client Certificate for SOLR (issued by just generated CA)
openssl req %NEW_KEY_ARGS% -nodes -out %CERTIFICATES_DIR%/browser.csr -keyout %CERTIFICATES_DIR%/browser.key ^
-subj "%BROWSER_CLIENT_CERT_DNAME%"

openssl ca -config openssl.cnf -extensions client_cert%EXT_SUFFIX% -days %CERT_VALIDITY_DURATION% -passin pass:%KEYSTORE_PASS% -batch -notext ^
-in %CERTIFICATES_DIR%/browser.csr -out %CERTIFICATES_DIR%/browser.cer

REM The macOS Keychain imports PKCS12 files only with 3DES encryption and a SHA-1 MAC
openssl pkcs12 -export -out %CERTIFICATES_DIR%/browser.p12 -inkey %CERTIFICATES_DIR%/browser.key ^
-in %CERTIFICATES_DIR%/browser.cer -password pass:%KEYSTORE_PASS% -certfile ca/certs/ca.cert.pem ^
-keypbe PBE-SHA1-3DES -certpbe PBE-SHA1-3DES -macalg sha1


REM ------------
REM SOLR
REM ------------

REM Include CA and Alfresco certificates in SOLR Truststore
keytool -import -trustcacerts -noprompt -alias ssl.alfresco.ca -file ca\certs\ca.cert.pem ^
-keystore %SOLR_KEYSTORES_DIR%\ssl.repo.client.truststore -storetype %TRUSTSTORE_TYPE% -storepass %TRUSTSTORE_PASS%

keytool -importcert -noprompt -alias ssl.repo -file %CERTIFICATES_DIR%\repository.cer ^
-keystore %SOLR_KEYSTORES_DIR%\ssl.repo.client.truststore -storetype %TRUSTSTORE_TYPE% -storepass %TRUSTSTORE_PASS%

keytool -importcert -noprompt -alias ssl.repo.client -file %CERTIFICATES_DIR%\solr.cer ^
-keystore %SOLR_KEYSTORES_DIR%\ssl.repo.client.truststore -storetype %TRUSTSTORE_TYPE% -storepass %TRUSTSTORE_PASS%

REM Create SOLR TrustStore password file
ECHO aliases=alfresco.ca,ssl.repo,ssl.repo.client>> %SOLR_KEYSTORES_DIR%\ssl-truststore-passwords.properties
ECHO keystore.password=%TRUSTSTORE_PASS%>> %SOLR_KEYSTORES_DIR%\ssl-truststore-passwords.properties
ECHO alfresco.ca.password=%TRUSTSTORE_PASS%>> %SOLR_KEYSTORES_DIR%\ssl-truststore-passwords.properties
ECHO ssl.repo.password=%TRUSTSTORE_PASS%>> %SOLR_KEYSTORES_DIR%\ssl-truststore-passwords.properties
ECHO ssl.repo.client.password=%TRUSTSTORE_PASS%>> %SOLR_KEYSTORES_DIR%\ssl-truststore-passwords.properties

REM Include SOLR Certificate in SOLR Keystore
keytool -importkeystore ^
-srckeystore %CERTIFICATES_DIR%\solr.p12 -destkeystore %SOLR_KEYSTORES_DIR%\ssl.repo.client.keystore ^
-srcstoretype PKCS12 -deststoretype %KEYSTORE_TYPE% ^
-srcstorepass %KEYSTORE_PASS% -deststorepass %KEYSTORE_PASS% ^
-srcalias 1 -destalias ssl.repo.client ^
-srckeypass %KEYSTORE_PASS% -destkeypass %KEYSTORE_PASS% ^
-noprompt

keytool -importcert -noprompt -alias alfresco.ca -file ca\certs\ca.cert.pem ^
-keystore %SOLR_KEYSTORES_DIR%\ssl.repo.client.keystore -storetype %KEYSTORE_TYPE% -storepass %KEYSTORE_PASS%

REM Create SOLR Keystore password file
ECHO aliases=ssl.alfresco.ca,ssl.repo.client>> %SOLR_KEYSTORES_DIR%\ssl-keystore-passwords.properties
ECHO keystore.password=%KEYSTORE_PASS%>> %SOLR_KEYSTORES_DIR%\ssl-keystore-passwords.properties
ECHO ssl.repo.client.password=%KEYSTORE_PASS%>> %SOLR_KEYSTORES_DIR%\ssl-keystore-passwords.properties
ECHO ssl.alfresco.ca.password=%KEYSTORE_PASS%>> %SOLR_KEYSTORES_DIR%\ssl-keystore-passwords.properties


REM --------------------
REM ZEPPELIN (SOLR JDBC)
REM --------------------

REM Copy ZEPPELIN stores
IF "%ALFRESCO_VERSION%" == "enterprise" (
  copy %SOLR_KEYSTORES_DIR%\ssl.repo.client.keystore %ZEPPELIN_KEYSTORES_DIR%\ssl.repo.client.keystore
  copy %SOLR_KEYSTORES_DIR%\ssl.repo.client.truststore %ZEPPELIN_KEYSTORES_DIR%\ssl.repo.client.truststore
)


REM --------------------
REM ALFRESCO
REM --------------------

REM Include CA and SOLR certificates in Alfresco Truststore
keytool -import -trustcacerts -noprompt -alias alfresco.ca -file ca\certs\ca.cert.pem ^
-keystore %ALFRESCO_KEYSTORES_DIR%\ssl.truststore -storetype %TRUSTSTORE_TYPE% -storepass %TRUSTSTORE_PASS%

keytool -importcert -noprompt -alias ssl.repo.client -file %CERTIFICATES_DIR%\solr.cer ^
-keystore %ALFRESCO_KEYSTORES_DIR%\ssl.truststore -storetype %TRUSTSTORE_TYPE% -storepass %TRUSTSTORE_PASS%

REM Create Alfresco TrustStore password file
ECHO aliases=alfresco.ca,ssl.repo.client>> %ALFRESCO_KEYSTORES_DIR%\ssl-truststore-passwords.properties
ECHO keystore.password=%TRUSTSTORE_PASS%>> %ALFRESCO_KEYSTORES_DIR%\ssl-truststore-passwords.properties
ECHO alfresco.ca.password=%TRUSTSTORE_PASS%>> %ALFRESCO_KEYSTORES_DIR%\ssl-truststore-passwords.properties
ECHO ssl.repo.client=%TRUSTSTORE_PASS%>> %ALFRESCO_KEYSTORES_DIR%\ssl-truststore-passwords.properties

REM Include Alfresco Certificate in Alfresco Keystore
keytool -importkeystore ^
-srckeystore %CERTIFICATES_DIR%\repository.p12 -destkeystore %ALFRESCO_KEYSTORES_DIR%\ssl.keystore ^
-srcstoretype PKCS12 -deststoretype %KEYSTORE_TYPE% ^
-srcstorepass %KEYSTORE_PASS% -deststorepass %KEYSTORE_PASS% ^
-srcalias 1 -destalias ssl.repo ^
-srckeypass %KEYSTORE_PASS% -destkeypass %KEYSTORE_PASS% ^
-noprompt

keytool -importcert -noprompt -alias ssl.alfresco.ca -file ca\certs\ca.cert.pem ^
-keystore %ALFRESCO_KEYSTORES_DIR%\ssl.keystore -storetype %KEYSTORE_TYPE% -storepass %KEYSTORE_PASS%

REM Create Alfresco Keystore password file
ECHO aliases=ssl.alfresco.ca,ssl.repo>> %ALFRESCO_KEYSTORES_DIR%\ssl-keystore-passwords.properties
ECHO keystore.password=%KEYSTORE_PASS%>> %ALFRESCO_KEYSTORES_DIR%\ssl-keystore-passwords.properties
ECHO ssl.repo.password=%KEYSTORE_PASS%>> %ALFRESCO_KEYSTORES_DIR%\ssl-keystore-passwords.properties
ECHO ssl.alfresco.ca.password=%KEYSTORE_PASS%>> %ALFRESCO_KEYSTORES_DIR%\ssl-keystore-passwords.properties

REM Generate Encryption Secret Key
keytool -genseckey -alias metadata -keypass %ENC_METADATA_PASS% -storepass %ENC_STORE_PASS% -keystore %ALFRESCO_KEYSTORES_DIR%\keystore ^
-storetype %ENC_STORE_TYPE% %ENC_KEY_ALG%

REM Create Alfresco Encryption password file
ECHO aliases=metadata>> %ALFRESCO_KEYSTORES_DIR%\keystore-passwords.properties
ECHO keystore.password=%ENC_STORE_PASS%>> %ALFRESCO_KEYSTORES_DIR%\keystore-passwords.properties
ECHO metadata.keyData=>> %ALFRESCO_KEYSTORES_DIR%\keystore-passwords.properties
ECHO metadata.algorithm=%ENC_KEY_ALGORITHM%>> %ALFRESCO_KEYSTORES_DIR%\keystore-passwords.properties
ECHO metadata.password=%ENC_METADATA_PASS%>> %ALFRESCO_KEYSTORES_DIR%\keystore-passwords.properties


REM --------------------
REM CLIENT
REM --------------------

REM Create client (browser) certificate
copy %CERTIFICATES_DIR%/browser.p12 %CLIENT_KEYSTORES_DIR%/browser.p12

REM Renaming files for current Alfresco Format
IF "%ALFRESCO_FORMAT%" == "current" (
    del %SOLR_KEYSTORES_DIR%\ssl-truststore-passwords.properties
    del %SOLR_KEYSTORES_DIR%\ssl-keystore-passwords.properties
    del %ALFRESCO_KEYSTORES_DIR%\ssl-truststore-passwords.properties
    del %ALFRESCO_KEYSTORES_DIR%\ssl-keystore-passwords.properties
    del %ALFRESCO_KEYSTORES_DIR%\keystore-passwords.properties
    move %SOLR_KEYSTORES_DIR%\ssl.repo.client.truststore %SOLR_KEYSTORES_DIR%\ssl-repo-client.truststore
    move %SOLR_KEYSTORES_DIR%\ssl.repo.client.keystore %SOLR_KEYSTORES_DIR%\ssl-repo-client.keystore
    move %ZEPPELIN_KEYSTORES_DIR%\ssl.repo.client.keystore %ZEPPELIN_KEYSTORES_DIR%\ssl-repo-client.keystore
    move %ZEPPELIN_KEYSTORES_DIR%\ssl.repo.client.truststore %ZEPPELIN_KEYSTORES_DIR%\ssl-repo-client.truststore
)

IF EXIST "%KEYSTORES_DIR%\%GENERATED_PASSWORDS_FILE%" (
  ECHO Generated passwords were written to %KEYSTORES_DIR%\%GENERATED_PASSWORDS_FILE%
)

IF DEFINED EC_PARAM_FILE IF EXIST "%EC_PARAM_FILE%" del "%EC_PARAM_FILE%"

GOTO :eof

REM Uses the encryption keystore password for the metadata key, and records it when it was generated
:useStorePasswordForMetadata
IF DEFINED ENC_METADATA_PASS IF NOT "%ENC_METADATA_PASS%"=="%ENC_STORE_PASS%" ECHO Warning: -encmetadatapass is ignored for the "current" format. The metadata key uses the -encstorepass password.
IF DEFINED ENC_STORE_PASS_GENERATED ECHO encryption.metadata.password=%ENC_STORE_PASS%>> %KEYSTORES_DIR%\%GENERATED_PASSWORDS_FILE%
SET ENC_METADATA_PASS=%ENC_STORE_PASS%
GOTO :eof

REM Creates the empty passwords file and gives access to the current user only
:createPasswordsFile
TYPE nul > %KEYSTORES_DIR%\%GENERATED_PASSWORDS_FILE%
icacls "%KEYSTORES_DIR%\%GENERATED_PASSWORDS_FILE%" /inheritance:r /grant:r "%USERNAME%:F" >nul
IF ERRORLEVEL 1 ECHO Warning: cannot limit access to %KEYSTORES_DIR%\%GENERATED_PASSWORDS_FILE% to the current user. Other users may read the generated passwords.
GOTO :eof

REM Sets variable %1 to a random password and records it with property name %2
:generatePassword
FOR /F %%i IN ('openssl rand -hex 16') DO SET %1=%%i
CALL ECHO %2=%%%1%%>> %KEYSTORES_DIR%\%GENERATED_PASSWORDS_FILE%
GOTO :eof

REM Subject Alternative Name provided through config file substitution
:subjectAlternativeNames
setlocal EnableDelayedExpansion
SET SERVICE_SERVER_NAME=%1
SET SED_HOSTNAMES=
IF DEFINED SERVICE_SERVER_NAME (
  REM Clear existing DNS.X lines in openssl.cnf file
  powershell -Command "(gc -Encoding utf8 openssl.cnf) | Where-Object {$_ -notmatch '^DNS\.'} | Set-Content openssl.cnf"

  REM Split given server names by "," separator
  REM Create a string that would place every hostname as a separate DNS.{counter} = {hostname} line
  SET COUNTER=0
  FOR %%a IN (%SERVICE_SERVER_NAME%) DO (
    SET /a COUNTER=COUNTER+1
    SET "SED_HOSTNAMES=!SED_HOSTNAMES!`nDNS.!COUNTER! = %%a"
  )

  REM Place that string in openssl.cnf file under [alt_names]
  powershell -Command "(gc -Encoding utf8 openssl.cnf) -replace '\[alt_names\]', \"[alt_names]!SED_HOSTNAMES!\" | Out-File -Encoding utf8 openssl.cnf"
  REM Remove BOM
  powershell -Command "(gc -Encoding utf8 openssl.cnf) | Foreach-Object {$_ -replace '\xEF\xBB\xBF', ''} | Set-Content openssl.cnf"
)
endlocal
GOTO :eof

:validityTooLong
ECHO Validity of the certificates must be at most 24855 days, received: %CERT_VALIDITY_DURATION%
EXIT /b 1
