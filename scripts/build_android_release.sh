#!/usr/bin/env bash
set -euo pipefail

# Build signed Android App Bundle (.aab) with production AdMob IDs.
# Debug builds (`flutter run`) still use Google Test IDs automatically.

flutter build appbundle --release \
  --android-project-arg admobAppId=ca-app-pub-5631675462787661~1965719054 \
  --dart-define=ADMOB_ANDROID_BANNER=ca-app-pub-5631675462787661/8215819679 \
  --dart-define=ADMOB_ANDROID_INTERSTITIAL=ca-app-pub-5631675462787661/4017167320 \
  --dart-define=ADMOB_ANDROID_REWARDED=ca-app-pub-5631675462787661/1391003988
