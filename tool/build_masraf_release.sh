#!/usr/bin/env bash
set -euo pipefail

# Masraf release build: do not remove or replace these values casually.
SUPABASE_URL='https://ufnquuuurwjyiacripoe.supabase.co'
SUPABASE_PUBLISHABLE_KEY='sb_publishable_M4f-_3pYTlVgC61YMme4hg_qcT_CYlY'
FLUTTER='/c/Users/hamza/AppData/devtools/flutter/bin/flutter'
APK='build/app/outputs/flutter-apk/app-release.apk'

export JAVA_HOME='C:/Program Files/Android/Android Studio/jbr'
export PATH="$JAVA_HOME/bin:/c/Users/hamza/AppData/devtools/flutter/bin:$PATH"

"$FLUTTER" build apk --release \
  --dart-define="SUPABASE_URL=$SUPABASE_URL" \
  --dart-define="SUPABASE_PUBLISHABLE_KEY=$SUPABASE_PUBLISHABLE_KEY"

if [[ ! -s "$APK" ]]; then
  echo 'ERROR: APK was not created.' >&2
  exit 1
fi

if ! grep -a -q "$SUPABASE_URL" "$APK"; then
  echo 'ERROR: APK does not contain the Masraf Supabase URL.' >&2
  exit 1
fi

size=$(wc -c < "$APK")
if [[ "$size" -lt 1000000 ]]; then
  echo "ERROR: APK is suspiciously small: $size bytes" >&2
  exit 1
fi

echo "OK: $APK ($size bytes)"
sha256sum "$APK"
echo 'OK: Masraf Supabase URL verified inside APK.'
