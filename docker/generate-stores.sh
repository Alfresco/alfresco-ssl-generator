#!/bin/bash

# Command of the Docker image: generates keystores, truststores and password files with run.sh.
# run.sh writes to /keystores, /ca and /certificates (WORKDIR /), and this script copies them to the /tmp volumes.
# The host folder can be mounted on /keystores or on /tmp/keystores.

set -o errexit
set -o pipefail
set -o nounset

# Succeeds when the folder has files or folders whose names do not start with a dot.
# Hidden files such as .DS_Store or .gitkeep do not count as generated stores.
function hasVisibleFiles {
  [ -n "$(find "$1" -mindepth 1 -maxdepth 1 ! -name '.*' -print 2>/dev/null | head -n 1)" ]
}

# A mounted keystores folder with files means the stores exist, so nothing is generated
if hasVisibleFiles /tmp/keystores || { mountpoint -q /keystores && hasVisibleFiles /keystores; }; then
  echo "Keystores folder is populated. Skipping generation..."
  exit 0
fi

# When /keystores is not mounted, its files come from an earlier run of this container
if ! mountpoint -q /keystores; then
  rm -rf /keystores
fi

ARGS=(
  -alfrescoversion "$ALFRESCO_VERSION"
  -keystoretype "$KEYSTORE_TYPE"
  -truststoretype "$TRUSTSTORE_TYPE"
  -cacertdname "$CA_CERT_DNAME"
  -repocertdname "$REPO_CERT_DNAME"
  -solrcertdname "$SOLR_CERT_DNAME"
  -browsercertdname "$BROWSER_CERT_DNAME"
  -caservername "$CA_SERVER_NAME"
  -alfrescoservername "$ALFRESCO_SERVER_NAME"
  -solrservername "$SOLR_SERVER_NAME"
  -alfrescoformat "$ALFRESCO_FORMAT"
  -cavalidityduration "$CA_VALIDITY_DURATION"
  -certvalidityduration "$CERT_VALIDITY_DURATION"
)

# Optional values: run.sh chooses a default, or generates a random password, when the parameter is not given
function addIfSet {
  if [ -n "${!2:-}" ]; then
    ARGS+=("$1" "${!2}")
  fi
}
addIfSet -keyalg KEY_ALG
addIfSet -keysize KEY_SIZE
addIfSet -keystorepass KEYSTORE_PASS
addIfSet -truststorepass TRUSTSTORE_PASS
addIfSet -encstorepass ENC_STORE_PASS
addIfSet -encmetadatapass ENC_METADATA_PASS
addIfSet -enckeyalg ENC_KEY_ALGORITHM

./run.sh "${ARGS[@]}"

cp -r /keystores /ca /certificates /tmp/

# run.sh runs as root, so the files get the owner and group of each mounted folder.
# Without this, the host user cannot read the passwords file, which has mode 600.
# A failed chown (for example on NFS with root_squash) only prints a warning, so the container still succeeds.
for DIR in /keystores /ca /certificates /tmp/keystores /tmp/ca /tmp/certificates; do
  chown -R --reference="$DIR" "$DIR" || echo "Warning: cannot change the owner of $DIR"
done
