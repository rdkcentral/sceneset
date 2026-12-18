#!/usr/bin/env bash
set -euo pipefail

workspace="${GITHUB_WORKSPACE:-$(pwd)}"
mkdir -p "$workspace/build" "$workspace/install"

interfaces_ref="2d88856b513caf9a1bfdbe222e6f023b8f504d9d"
ralf_ref="f2ef8cb017e1f960a76427a4addf86c88d7a65ec"
git clone --depth 1 --branch R4.4.3 https://github.com/rdkcentral/ThunderTools "$workspace/ThunderTools"
git clone --depth 1 --branch R4.4.3 https://github.com/rdkcentral/Thunder "$workspace/Thunder"
git clone --depth 1 --branch R4.4.3 https://github.com/rdkcentral/ThunderInterfaces "$workspace/ThunderInterfaces"
git clone --depth 1 --branch v1.15.0 https://github.com/google/googletest "$workspace/googletest"
git clone https://github.com/rdkcentral/entservices-apis "$workspace/entservices-apis"
git -C "$workspace/entservices-apis" checkout "$interfaces_ref"
git clone https://github.com/rdkcentral/ralf-utils "$workspace/ralf-utils"
git -C "$workspace/ralf-utils" checkout "$ralf_ref"

cmake -G Ninja -S "$workspace/ThunderTools" -B "$workspace/build/ThunderTools" \
  -DCMAKE_INSTALL_PREFIX="$workspace/install/usr" \
  -DCMAKE_MODULE_PATH="$workspace/install/tools/cmake" \
  -DGENERIC_CMAKE_MODULE_PATH="$workspace/install/tools/cmake"
cmake --build "$workspace/build/ThunderTools" --target install --parallel
cmake -G Ninja -S "$workspace/Thunder" -B "$workspace/build/Thunder" \
  -DCMAKE_INSTALL_PREFIX="$workspace/install/usr" \
  -DCMAKE_MODULE_PATH="$workspace/install/tools/cmake" \
  -DBUILD_TYPE=Debug -DBINDING=127.0.0.1 -DPORT=9998
cmake --build "$workspace/build/Thunder" --target install --parallel
cmake -G Ninja -S "$workspace/ThunderInterfaces" -B "$workspace/build/ThunderInterfaces" \
  -DCMAKE_INSTALL_PREFIX="$workspace/install/usr" \
  -DCMAKE_MODULE_PATH="$workspace/install/tools/cmake"
cmake --build "$workspace/build/ThunderInterfaces" --target install --parallel
cmake -G Ninja -S "$workspace/ralf-utils" -B "$workspace/build/ralf-utils" \
  -DCMAKE_INSTALL_PREFIX="$workspace/install/usr" \
  -DRALF_UTILS_BUILD_UNIT_TESTS=OFF -DRALF_UTILS_BUILD_TOOLS=OFF
cmake --build "$workspace/build/ralf-utils" --parallel
cmake --install "$workspace/build/ralf-utils"
cmake -G Ninja -S "$workspace/googletest" -B "$workspace/build/googletest" \
  -DCMAKE_INSTALL_PREFIX="$workspace/install/usr" \
  -DCMAKE_MODULE_PATH="$workspace/install/tools/cmake" \
  -DGENERIC_CMAKE_MODULE_PATH="$workspace/install/tools/cmake" \
  -DCMAKE_BUILD_TYPE=Debug -DBUILD_GMOCK=ON -DBUILD_SHARED_LIBS=OFF \
  -DCMAKE_POSITION_INDEPENDENT_CODE=ON
cmake --build "$workspace/build/googletest" --parallel
cmake --install "$workspace/build/googletest"

mkdir -p "$workspace/install/usr/include/WPEFramework/interfaces"
for header in AppManager/IAppManager.h PreinstallManager/IPreinstallManager.h \
              AppPackageManager/IAppPackageManager.h SystemServices/ISystemServices.h; do
  cp "$workspace/entservices-apis/apis/$header" \
    "$workspace/install/usr/include/WPEFramework/interfaces/$(basename "$header")"
done
cat > "$workspace/install/usr/include/WPEFramework/interfaces/Ids.h" <<'EOF'
#pragma once
#include <WPEFramework/core/core.h>
namespace WPEFramework { namespace Exchange {
enum InterfaceIds : uint32_t {
  ID_APPMANAGER = 0x00000200, ID_APPMANAGER_NOTIFICATION = 0x00000201,
  ID_LOADED_APP_INFO_ITERATOR = 0x00000202,
  ID_PREINSTALL_MANAGER = 0x00000210, ID_PREINSTALL_MANAGER_NOTIFICATION = 0x00000211,
  ID_PACKAGE_DOWNLOADER = 0x00000220, ID_PACKAGE_INFO_ITERATOR = 0x00000221,
  ID_PACKAGE_DOWNLOADER_NOTIFICATION = 0x00000222,
  ID_PACKAGE_INSTALLER = 0x00000230, ID_PACKAGE_ITERATOR = 0x00000231,
  ID_PACKAGE_INSTALLER_NOTIFICATION = 0x00000232,
  ID_PACKAGE_KEY_VALUE_ITERATOR = 0x00000233, ID_PACKAGE_HANDLER = 0x00000240,
  ID_PACKAGE_LOCK_ITERATOR = 0x00000241, ID_PACKAGE_CACHE_INITIALIZER = 0x00000242,
  ID_APP_PACKAGE_MANAGER_CONFIG = 0x00000243,
  ID_SYSTEMSERVICES = 0x00000250, ID_SYSTEMSERVICES_NOTIFICATION = 0x00000251,
  ID_SYSTEMSERVICES_WAKEUPSOURCES_ITERATOR = 0x00000252
};
} }
EOF
sed -i '1i#include "Ids.h"' \
  "$workspace/install/usr/include/WPEFramework/interfaces/IAppManager.h"
sed -i 's/APP_ERROR_REASON_UNKNOWN/APP_ERROR_REASON_NONE = 0, APP_ERROR_REASON_UNKNOWN/g' \
  "$workspace/install/usr/include/WPEFramework/interfaces/IAppManager.h"
