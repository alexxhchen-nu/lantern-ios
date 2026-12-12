#!/usr/bin/env bash
# Simulator-only build and tests. No certificates, profiles, or secrets.
# Runner and Xcode are pinned to the versions listed in
# actions/runner-images images/macos/macos-26-arm64-Readme.md
# (macos-26 is the arm64 image behind macos-latest; default Xcode is 26.6;
# iPhone 17 on iOS 26.5 is an installed simulator).
set -euo pipefail

cd "$(dirname "$0")/.."

echo "Xcode: $(xcodebuild -version | tr '\n' ' ')"

if ! command -v xcodegen >/dev/null 2>&1; then
  echo "Installing XcodeGen"
  HOMEBREW_NO_AUTO_UPDATE=1 brew install xcodegen
fi

xcodegen generate

SIGNING=(
  CODE_SIGNING_ALLOWED=NO
  CODE_SIGNING_REQUIRED=NO
  CODE_SIGN_IDENTITY=
  CODE_SIGN_STYLE=Manual
  DEVELOPMENT_TEAM=
  PROVISIONING_PROFILE_SPECIFIER=
  ENABLE_DEBUG_DYLIB=NO
)

pretty() {
  if command -v xcbeautify >/dev/null 2>&1; then
    xcbeautify
  else
    cat
  fi
}

echo "Building for the iOS Simulator"
set -o pipefail
xcodebuild build \
  -project Lantern.xcodeproj \
  -scheme Lantern \
  -destination 'generic/platform=iOS Simulator' \
  -configuration Debug \
  "${SIGNING[@]}" \
  | pretty

# Prefer the simulator documented for this image (iPhone 17, iOS 26.5).
# If a newer image dropped that runtime, use the newest installed iPhone instead.
DESTINATION="$(python3 - <<'PY'
import json, subprocess, sys
raw = subprocess.check_output(["xcrun", "simctl", "list", "devices", "available", "-j"])
data = json.loads(raw)
preferred = None
fallback = None
for runtime, devices in data.get("devices", {}).items():
    marker = "iOS-"
    if marker not in runtime:
        continue
    version = runtime.split(marker, 1)[1].replace("-", ".")
    phones = [d for d in devices if d.get("isAvailable") and d.get("name", "").startswith("iPhone")]
    exact = [d for d in phones if d["name"] == "iPhone 17"]
    chosen = exact[0] if exact else (phones[0] if phones else None)
    if not chosen:
        continue
    parts = tuple(int(piece) for piece in version.split(".") if piece.isdigit())
    candidate = (parts, chosen["name"], version)
    if chosen["name"] == "iPhone 17" and version == "26.5":
        preferred = candidate
    if fallback is None or parts > fallback[0]:
        fallback = candidate
chosen = preferred or fallback
if chosen is None:
    sys.exit("no available iPhone simulator")
print(f"platform=iOS Simulator,name={chosen[1]},OS={chosen[2]}")
PY
)"

echo "Testing on ${DESTINATION}"
set +e
xcodebuild test \
  -project Lantern.xcodeproj \
  -scheme Lantern \
  -destination "${DESTINATION}" \
  -configuration Debug \
  -parallel-testing-enabled NO \
  -resultBundlePath TestResults.xcresult \
  "${SIGNING[@]}" \
  | pretty
test_status=${PIPESTATUS[0]}
set -e

# Screenshots are attached by LanternUITests.testCapturesMainScreens.
# Export even when tests fail so the artifact is still uploaded.
export_status=0
bash scripts/export-screenshots.sh || export_status=$?

if [[ "${test_status}" -ne 0 ]]; then
  exit "${test_status}"
fi
exit "${export_status}"
