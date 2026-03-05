#!/bin/bash

# Usage: ./rename_asterisk_recording.sh /path/to/file.wav

if [ $# -ne 1 ]; then
  echo "Usage: $0 /path/to/file.wav"
  exit 1
fi

FILE="$1"

BASENAME="$(basename "$FILE")"
DIRNAME="$(dirname "$FILE")"

# Extract uniqueid (between final '-' and '.wav')
UNIQUEID=$(echo "$BASENAME" | awk -F'-' '{print $(NF)}' | sed 's/\.wav$//')
if [ -z "$UNIQUEID" ]; then
  echo "Could not extract uniqueid from filename"
  exit 2
fi

# Update these as appropriate
DBUSER="DBUSERHERE"
DBPASS="DBPASSWORDHERE"
DBHOST="localhost"
DBNAME="asteriskcdrdb"

# Query RG
RG=$(mysql -u"$DBUSER" -p"$DBPASS" -h "$DBHOST" -Nse "SELECT dst FROM cdr WHERE linkedid = '$UNIQUEID' AND dcontext = 'ext-group' ORDER BY sequence DESC LIMIT 1;" "$DBNAME")
if [ -z "$RG" ]; then
  RG="NO_RG"
fi

# Query CALLER (src from ext-group context = the inbound caller's number)
CALLER=$(mysql -u"$DBUSER" -p"$DBPASS" -h "$DBHOST" -Nse "SELECT src FROM cdr WHERE linkedid = '$UNIQUEID' AND dcontext = 'ext-group' ORDER BY sequence ASC LIMIT 1;" "$DBNAME")
if [ -z "$CALLER" ]; then
  CALLER="NO_CALLER"
fi

# Query RECIP
RECIP=$(mysql -u"$DBUSER" -p"$DBPASS" -h "$DBHOST" -Nse "SELECT dst FROM cdr WHERE linkedid = '$UNIQUEID' AND dcontext = 'from-internal' AND lastapp = 'dial' ORDER BY sequence DESC LIMIT 1;" "$DBNAME")
if [ -z "$RECIP" ]; then
  RECIP="NO_RECIP"
fi

# Compose new filename
## This currently prepends the filename with "X_" to allow for easier monitoring by our other scripts
NEWFILE="$DIRNAME/X_${RG}_${CALLER}_${RECIP}_${UNIQUEID}.wav"

# Rename the file
mv "$FILE" "$NEWFILE"
echo "Renamed file to: $NEWFILE"
