@ECHO OFF

REM This script is generating a Root CA

REM Open script through new cmd, to not save password inputs in command line history
IF "%~1"=="-clearhistory" GOTO :scriptStart
CMD /S /C "%~f0 -clearhistory %*"
EXIT /b

:scriptStart

REM ----------
REM DIRECTORIES
REM ----------
SET CA_DIR=ca
SET KEYSTORES_DIR=keystores
SET CERTIFICATES_DIR=certificates

REM ----------
REM PARAMETERS
REM ----------

REM Distinguished name of the CA
SET CA_DNAME=/C=GB/ST=UK/L=Maidenhead/O=Alfresco Software Ltd./OU=Unknown/CN=Custom Alfresco CA

REM Alfresco and SOLR server names, to be used as Alternative Name in the certificates
SET CA_SERVER_NAME=localhost

REM Key algorithm for new keys: ec for ECDSA P-384, or rsa.
REM When not set: ec, or rsa when KEY_SIZE is set
SET KEY_ALG=
REM RSA key length (3072, 4096), at least 3072, by default 3072. Used only for RSA keys
SET KEY_SIZE=
REM Default password for every keystore and private key
SET KEYSTORE_PASS=password_placeholder

REM Validity of the Root CA in days (5 years). Longer than the 730 day default of run_additional.cmd certificates
SET VALIDITY_DURATION=1825

REM Parse params from command line
:loop
IF NOT "%1"=="" (
  IF "%1"=="-clearhistory" (
    REM clearhistory is a helper parameter for not storing passwords in command line history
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
  REM 3072, 4096, ... only for -keyalg rsa
  IF "%1"=="-keysize" (
    SHIFT
    SET KEY_SIZE=%2
    SHIFT
    GOTO loop
  )
  REM Password for keystore and private key
  IF "%1"=="-keystorepass" (
    SHIFT
    SET KEYSTORE_PASS=%2
    SHIFT
    GOTO loop
  )
  REM DName for CA issuing the certificates
  IF "%1"=="-certdname" (
    SHIFT
    SET CA_DNAME=%~2
    SHIFT
    GOTO loop
  )
  REM DNS name for CA Server
  IF "%1"=="-servername" (
    SHIFT
    SET CA_SERVER_NAME=%~2
    SHIFT
    GOTO loop
  )
  REM Validity of Root CA certificate in days
  IF "%1"=="-validityduration" (
    SHIFT
    SET VALIDITY_DURATION=%~2
    SHIFT
    GOTO loop
  )
  ECHO An invalid parameter was received: %1
  ECHO Allowed parameters:
  ECHO   -keyalg
  ECHO   -keysize
  ECHO   -keystorepass
  ECHO   -certdname
  ECHO   -servername
  ECHO   -validityduration
  EXIT /b
)

CALL ./utils_key_algorithm.cmd
IF ERRORLEVEL 1 EXIT /b 1

ECHO %VALIDITY_DURATION%| findstr /R "^[1-9][0-9]*$" >nul
IF ERRORLEVEL 1 (
  ECHO Minimum validity of Root CA is 1 day
  EXIT /b 1
)

REM If target folder for Keystores is not empty, skip generation
FOR /F %%A in ('dir /b /a %KEYSTORES_DIR%') DO (
  ECHO Keystores folder is not empty, skipping generation process...
  EXIT /b
)

setlocal enabledelayedexpansion

CALL :cleanupFolders

CALL :readKeystorePassword
IF ERRORLEVEL 1 ( EXIT /b 1 )

REM ------------
REM CA
REM ------------

mkdir %CA_DIR%\certs %CA_DIR%\crl %CA_DIR%\newcerts %CA_DIR%\private
TYPE nul > %CA_DIR%\index.txt
ECHO 1000 > %CA_DIR%\serial

CALL ./utils_key_algorithm.cmd -createparameters
IF ERRORLEVEL 1 EXIT /b 1

IF "%KEY_ALG%"=="ec" (
  openssl genpkey -paramfile "%EC_PARAM_FILE%" -aes256 -pass pass:!KEYSTORE_PASS! -out %CA_DIR%\private\ca.key.pem
) ELSE (
  openssl genrsa -aes256 -passout pass:!KEYSTORE_PASS! -out %CA_DIR%\private\ca.key.pem %KEY_SIZE%
)

CALL ./utils_san.cmd "%CA_SERVER_NAME%"

openssl req -config openssl.cnf ^
      -key %CA_DIR%\private\ca.key.pem ^
      -new -x509 -days %VALIDITY_DURATION% -sha384 -extensions v3_ca ^
      -out %CA_DIR%\certs\ca.cert.pem ^
      -subj "%CA_DNAME%" ^
      -passin pass:!KEYSTORE_PASS!

IF DEFINED EC_PARAM_FILE IF EXIST "%EC_PARAM_FILE%" del "%EC_PARAM_FILE%"
	  
endlocal
	  
GOTO :eof

:readKeystorePassword
  SET PASSWORD=%KEYSTORE_PASS%
  CALL ./utils_password_prompt.cmd "Root CA"
  IF ERRORLEVEL 1 ( EXIT /b 1 )
  SET KEYSTORE_PASS=!PASSWORD!
GOTO :eof

:cleanupFolders
  REM Remove previous working directories and certificates
  IF EXIST "%CA_DIR%" (
    rmdir /s /q %CA_DIR%
  )
  mkdir %CA_DIR%

  IF NOT EXIST "%KEYSTORES_DIR%" (
    mkdir %KEYSTORES_DIR%
  )

  IF EXIST "%CERTIFICATES_DIR%" (
    rmdir /s /q %CERTIFICATES_DIR%
  )
  mkdir %CERTIFICATES_DIR%
GOTO :eof
