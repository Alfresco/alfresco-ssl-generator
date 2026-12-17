@ECHO OFF

REM Checks KEY_ALG and KEY_SIZE, then sets:
REM   NEW_KEY_ARGS: arguments for "openssl req" to create a new private key
REM   EXT_SUFFIX: suffix of the openssl.cnf extension section, "_ec" for ECDSA keys
REM Accepted values for -keyalg: ec for ECDSA P-384, or rsa for RSA with -keysize bits, at least 3072

IF "%KEY_ALG%"=="ec" (
  SET "NEW_KEY_ARGS=-newkey ec -pkeyopt ec_paramgen_curve:P-384"
  SET EXT_SUFFIX=_ec
  EXIT /b 0
)
IF NOT "%KEY_ALG%"=="rsa" (
  ECHO Unsupported key algorithm %KEY_ALG%, valid values are ec/rsa
  EXIT /b 1
)
ECHO %KEY_SIZE%| findstr /R "^[0-9][0-9]*$" >nul
IF ERRORLEVEL 1 GOTO :invalidKeySize
IF %KEY_SIZE% LSS 3072 GOTO :invalidKeySize
SET "NEW_KEY_ARGS=-newkey rsa:%KEY_SIZE%"
SET EXT_SUFFIX=
EXIT /b 0

:invalidKeySize
ECHO RSA key size must be a number of at least 3072 bits, received: %KEY_SIZE%
EXIT /b 1
