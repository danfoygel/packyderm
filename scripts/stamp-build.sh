#!/bin/sh
# Stamps the built app's Info.plist with the newest commit of main it contains (BugFilerMainCommit) and that commit's
# date (BugFilerMainCommitDate), which `AppBuild.stamped()` reads: a fix merged into main by then is in this build.
#
# Copy it into the app's repository and run it as the app target's last build phase, with
# ENABLE_USER_SCRIPT_SANDBOXING = NO (it runs git and edits the built Info.plist). In XcodeGen:
#
#   postBuildScripts:
#     - name: Stamp the build for BugFiler
#       basedOnDependencyAnalysis: false
#       script: tools/stamp-build.sh
#
# The main branch is "main" unless given as the first argument. A build outside git, or from history that shares
# nothing with main, isn't stamped: its reports are fixed as soon as their issues close.
set -eu

branch="${1:-main}"
plist="${TARGET_BUILD_DIR}/${INFOPLIST_PATH}"

put() {
  /usr/libexec/PlistBuddy -c "Delete :$1" "$plist" >/dev/null 2>&1 || true
  /usr/libexec/PlistBuddy -c "Add :$1 string $2" "$plist"
}

cd "${SRCROOT}"
git rev-parse HEAD >/dev/null 2>&1 || exit 0
# Nothing fetches here, so either ref can be stale: take the newer of the two merge bases.
base=$( { git merge-base HEAD "origin/${branch}"; git merge-base HEAD "${branch}"; } 2>/dev/null \
  | xargs -n1 git show -s --format='%ct %H' 2>/dev/null | sort -n | tail -1 | cut -d' ' -f2)
[ -n "$base" ] || exit 0
put BugFilerMainCommit "$(git rev-parse --short=12 "$base")"
put BugFilerMainCommitDate "$(git show -s --format=%cI "$base")"
