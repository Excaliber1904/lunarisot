# Our overlay of vcpkg's community triplet x64-windows-static-release (deploy/ltc/build-otc.ps1 points
# VCPKG_OVERLAY_TRIPLETS here; owner D74, deploy/CLIENT-LAUNCH-RESEARCH.md D-16): every library static with the static
# CRT, as OTClient's release builds them, except OpenAL Soft (LGPL-2.0 or later), built as OpenAL32.dll beside the exe
# so a player may replace it with their own build. (Changing this file changes every library's vcpkg hash: the next
# build rebuilds them all once.)
set(VCPKG_TARGET_ARCHITECTURE x64)
set(VCPKG_CRT_LINKAGE static)
set(VCPKG_LIBRARY_LINKAGE static)

set(VCPKG_BUILD_TYPE release)

if(PORT STREQUAL "openal-soft")
    set(VCPKG_LIBRARY_LINKAGE dynamic)
endif()
