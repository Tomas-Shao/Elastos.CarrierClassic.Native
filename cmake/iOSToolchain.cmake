# Configurable variables.

# IOS_PLATFORM [iphoneos | iphonesimulator]
# IOS_ARCH optional(default arm64 for iphoneos, x86_64 for iphonesimulator)

# Targeting system
set(CMAKE_SYSTEM_NAME Darwin)
set(CMAKE_C_COMPILER_ID Clang)
set(IOS_DEPLOYMENT_TARGET "13.0")
set(IOS TRUE)

set(CMAKE_MODULE_PATH ${CMAKE_CURRENT_LIST_DIR})
include(CheckBuildOptions)

# Check iOS Platform target variable invalid.
check_build_option(IOS_PLATFORM)
if(${IOS_PLATFORM} STREQUAL "NOTFOUND")
    message(FATAL_ERROR "Variable IOS_PLATFORM not set")
endif()

# Allow IOS_ARCH to be overridden on the command line (-DIOS_ARCH=arm64) so
# iphonesimulator can target arm64 (Apple Silicon sim) as well as x86_64.
if(NOT DEFINED IOS_ARCH OR "${IOS_ARCH}" STREQUAL "")
    if(${IOS_PLATFORM} STREQUAL "iphoneos")
        set(IOS_ARCH "arm64")
    else()
        set(IOS_ARCH "x86_64")
    endif()
endif()

# Update CMAKE_TOOLCHAIN_FILE to absolute path
get_filename_component(CMAKE_TOOLCHAIN_FILE
        "${CMAKE_TOOLCHAIN_FILE}"
        ABSOLUTE
        BASE_DIR "${CMAKE_CURRENT_BINARY_DIR}")

# CMAKE_SYSTEM_PROCESSOR
set(CMAKE_SYSTEM_PROCESSOR  ${IOS_ARCH})
# CMAKE_OSX_ARCHITECTURES
set(CMAKE_OSX_ARCHITECTURES ${IOS_ARCH})

# CMAKE_OSX_SYSROOT
execute_process(
    COMMAND xcodebuild -version -sdk ${IOS_PLATFORM} Path
    OUTPUT_VARIABLE IOS_SYSROOT
    ERROR_QUIET
    OUTPUT_STRIP_TRAILING_WHITESPACE)

set(CMAKE_OSX_SYSROOT ${IOS_SYSROOT})

# CMAKE_SYSTEM_VERSION
execute_process(
    COMMAND xcodebuild -sdk ${CMAKE_OSX_SYSROOT} -version SDKVersion
    OUTPUT_VARIABLE IOS_SDK_VERSION
    ERROR_QUIET
    OUTPUT_STRIP_TRAILING_WHITESPACE)

set(CMAKE_SYSTEM_VERSION ${IOS_SDK_VERSION})

# CMAKE_<lang>_FLAGS
# Bitcode was deprecated and removed in Xcode 14+; -fembed-bitcode now errors.
set(IOS_BITCODE_FLAG "")

# The simulator-vs-device distinction is the platform, not the arch (arm64 is
# valid on both). Pick the deployment-target flag from IOS_PLATFORM so an
# arm64 simulator slice is tagged PLATFORM_IOSSIMULATOR, not PLATFORM_IOS.
if(${IOS_PLATFORM} STREQUAL "iphonesimulator")
    set(IOS_DEPLOYMENT_TARGET_FLAG "-mios-simulator-version-min=")
else()
    set(IOS_DEPLOYMENT_TARGET_FLAG "-miphoneos-version-min=")
endif()
set(IOS_ARCH_FLAGS "-arch ${IOS_ARCH} -D__${IOS_ARCH}__")

string(CONCAT _CMAKE_C_FLAGS
    "${CAKE_C_FLAGS_INIT}"
    "${IOS_DEPLOYMENT_TARGET_FLAG}${IOS_DEPLOYMENT_TARGET} "
    "${IOS_ARCH_FLAGS} "
    "${IOS_BITCODE_FLAG} "
    "-fobjc-abi-version=2 "
    # This 2021 C codebase trips many warnings on modern clang (Xcode 26);
    # keep them non-fatal so -Werror in individual deps doesn't break us.
    "-Wno-error "
    "-isysroot ${CMAKE_OSX_SYSROOT}")

set(CMAKE_C_FLAGS ${_CMAKE_C_FLAGS})
set(CMAKE_CXX_FLAGS ${_CMAKE_C_FLAGS})
