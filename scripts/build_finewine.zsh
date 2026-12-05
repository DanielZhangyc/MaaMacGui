#!/usr/bin/env zsh
set -euo pipefail

# Build MaaMacGui against sibling ../MaaAssistantArknights/{build,resource}
# while keeping MeoAsstMac.xcodeproj/project.pbxproj 100% upstream-compatible
# (../../build/*.xcframework and ../../../../resource).

SCRIPT_DIR="${0:A:h}"
GUI_DIR="${SCRIPT_DIR:h}"
MAA_ROOT="${MAA_ROOT:-${GUI_DIR:h}/MaaAssistantArknights}"
DERIVED_DATA="${DERIVED_DATA:-${GUI_DIR}/DerivedData}"
STAGE_ROOT="${DERIVED_DATA}/xcode_stage"
STAGE_GUI="${STAGE_ROOT}/src/MaaMacGui"
CONFIGURATION="${CONFIGURATION:-Debug}"
CODE_SIGN_IDENTITY="${CODE_SIGN_IDENTITY:--}"

if [[ ! -d "${MAA_ROOT}/build/MaaCore.xcframework" ]]; then
    echo "error: MaaCore.xcframework not found under ${MAA_ROOT}/build" >&2
    exit 1
fi
if [[ ! -d "${MAA_ROOT}/build/finewine_bridge.xcframework" ]]; then
    echo "error: finewine_bridge.xcframework not found under ${MAA_ROOT}/build" >&2
    exit 1
fi
if [[ ! -d "${MAA_ROOT}/resource/platform_diff/PC/resource" ]]; then
    echo "error: resource/platform_diff/PC/resource not found under ${MAA_ROOT}" >&2
    exit 1
fi

rm -rf "${STAGE_ROOT}"
mkdir -p "${STAGE_GUI}/MeoAsstMac.xcodeproj" "${STAGE_GUI}/MeoAsstMac/Resources"

ln -s "${MAA_ROOT}/build" "${STAGE_ROOT}/build"
ln -s "${MAA_ROOT}/resource" "${STAGE_ROOT}/resource"

for item in ExternalTools Packages Resources Version.xcconfig README.md; do
    ln -s "${GUI_DIR}/${item}" "${STAGE_GUI}/${item}"
done

for item in "${GUI_DIR}"/MeoAsstMac/*(N); do
    base="${item:t}"
    if [[ "${base}" == "Resources" ]]; then
        continue
    elif [[ "${base}" == "AppIcon.icon" || "${base}" == "Assets.xcassets" || "${base}" == "Preview Content" ]]; then
        cp -R "${item}" "${STAGE_GUI}/MeoAsstMac/${base}"
    else
        ln -s "${item}" "${STAGE_GUI}/MeoAsstMac/${base}"
    fi
done

for item in "${GUI_DIR}"/MeoAsstMac.xcodeproj/*(N); do
    base="${item:t}"
    if [[ "${base}" == "xcuserdata" ]]; then
        continue
    fi
    ln -s "${item}" "${STAGE_GUI}/MeoAsstMac.xcodeproj/${base}"
done

EXTRA_XCODE_ARGS=()
if [[ "${CODE_SIGN_IDENTITY}" == "-" ]]; then
    EXTRA_XCODE_ARGS+=(
        ARCHS=arm64
        ONLY_ACTIVE_ARCH=YES
        ENABLE_HARDENED_RUNTIME=NO
    )
fi

xcodebuild \
    -project "${STAGE_GUI}/MeoAsstMac.xcodeproj" \
    -scheme MAA \
    -configuration "${CONFIGURATION}" \
    -destination "platform=macOS,arch=arm64" \
    -derivedDataPath "${DERIVED_DATA}" \
    -skipMacroValidation \
    CODE_SIGN_STYLE=Manual \
    DEVELOPMENT_TEAM="" \
    PROVISIONING_PROFILE_SPECIFIER="" \
    CODE_SIGN_IDENTITY="${CODE_SIGN_IDENTITY}" \
    "${EXTRA_XCODE_ARGS[@]}" \
    "$@"

APP_PATH="${DERIVED_DATA}/Build/Products/${CONFIGURATION}/MAA.app"
echo "Built: ${APP_PATH}"
