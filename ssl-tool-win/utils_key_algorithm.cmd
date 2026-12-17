@ECHO OFF

REM Checks KEY_ALG and KEY_SIZE, then sets:
REM   KEY_ALG: when not set, ec, or rsa when KEY_SIZE is set
REM   KEY_SIZE: when not set, 3072 for RSA keys
REM   EC_KEY_OPTS: openssl options for ECDSA P-384 keys with a named curve. Java does not accept
REM     explicit curve parameters, which OpenSSL 1.0.x writes by default
REM   NEW_KEY_ARGS: arguments for "openssl req" to create a new private key
REM   EXT_SUFFIX: suffix of the openssl.cnf extension section, "_ec" for ECDSA keys
REM Accepted values for -keyalg, in any case: ec for ECDSA P-384, or rsa for RSA with -keysize bits, at least 3072

SET "EC_KEY_OPTS=-pkeyopt ec_paramgen_curve:P-384 -pkeyopt ec_param_enc:named_curve"
IF NOT DEFINED KEY_ALG (
  IF DEFINED KEY_SIZE (
    SET KEY_ALG=rsa
  ) ELSE (
    SET KEY_ALG=ec
  )
)
IF /I "%KEY_ALG%"=="ec" SET KEY_ALG=ec
IF /I "%KEY_ALG%"=="rsa" SET KEY_ALG=rsa
IF "%KEY_ALG%"=="ec" (
  IF DEFINED KEY_SIZE ECHO Warning: -keysize %KEY_SIZE% is ignored, ECDSA keys always use the P-384 curve.
  SET "NEW_KEY_ARGS=-newkey ec %EC_KEY_OPTS%"
  SET EXT_SUFFIX=_ec
  EXIT /b 0
)
IF NOT "%KEY_ALG%"=="rsa" (
  ECHO Unsupported key algorithm %KEY_ALG%, valid values are ec/rsa
  EXIT /b 1
)
IF NOT DEFINED KEY_SIZE SET KEY_SIZE=3072
ECHO %KEY_SIZE%| findstr /R "^[0-9][0-9]*$" >nul
IF ERRORLEVEL 1 GOTO :invalidKeySize
IF %KEY_SIZE% LSS 3072 GOTO :invalidKeySize
SET "NEW_KEY_ARGS=-newkey rsa:%KEY_SIZE%"
SET EXT_SUFFIX=
EXIT /b 0

:invalidKeySize
ECHO RSA key size must be a number of at least 3072 bits, received: %KEY_SIZE%
ECHO Use -keyalg ec for ECDSA P-384 keys, or -keysize 3072 or more for RSA keys.
EXIT /b 1
