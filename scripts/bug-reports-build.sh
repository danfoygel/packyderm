#!/bin/sh
# The app target's last build phase, before signing. Bug reports (BugFiler) are in Debug builds only: the ones run
# from Xcode and the ones bugflow installs on the family's devices.
#
# - Debug: puts the bug report token in the built Info.plist (BugReportToken, read by Packyderm/App/BugReports.swift)
#   and stamps the build for BugFiler (scripts/stamp-build.sh). The token is $BUG_REPORT_TOKEN if set, else the Mac's
#   keychain item "packyderm-bug-reports": a fine-grained token for danfoygel/packyderm-bugs with only Issues read and
#   write (BugFiler's README, "Token"). Store it once with
#       security add-generic-password -U -a "$USER" -s packyderm-bug-reports -w
#   Without it the app still builds, and reports wait on the phone.
# - Anything else (Release, the App Store): no token. project.yml keeps BugFiler out (EXCLUDED_SOURCE_FILE_NAMES);
#   any of its resource bundles that got in are removed here too, so its privacy manifests stay out of the app's
#   privacy report (appstore/SUBMISSION.md says "Data Not Collected").
set -eu

app="${TARGET_BUILD_DIR}/${WRAPPER_NAME}"
plist="${TARGET_BUILD_DIR}/${INFOPLIST_PATH}"
/usr/libexec/PlistBuddy -c "Delete :BugReportToken" "$plist" >/dev/null 2>&1 || true

if [ "${CONFIGURATION}" != Debug ]; then
  rm -rf "$app"/BugFiler_*.bundle
  exit 0
fi

token="${BUG_REPORT_TOKEN:-$(security find-generic-password -s packyderm-bug-reports -w 2>/dev/null || true)}"
[ -z "$token" ] || /usr/libexec/PlistBuddy -c "Add :BugReportToken string $token" "$plist"
exec "${SRCROOT}/scripts/stamp-build.sh"
