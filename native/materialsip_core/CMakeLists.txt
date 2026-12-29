cmake_minimum_required(VERSION 3.22)
project(materialsip_core LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_POSITION_INDEPENDENT_CODE ON)

if(MSVC)
  add_compile_options(/MP)
endif()

# Prefer CMake-installed pjproject (built via scripts/build_native.ps1 or
# scripts/build_native_linux.sh); fall back to system libpjproject via pkg-config
# for distro packages (Debian/Ubuntu, Arch Linux, Nix).
find_package(Pj CONFIG QUIET)
if(Pj_FOUND)
  set(MATERIALSIPS_PJ_TARGET Pj::pjsua2)
else()
  find_package(PkgConfig REQUIRED)
  pkg_check_modules(PJPROJECT REQUIRED IMPORTED_TARGET libpjproject)
  set(MATERIALSIPS_PJ_TARGET PkgConfig::PJPROJECT)
endif()

add_library(materialsip_core SHARED
  materialsip_core.cpp
  materialsip_core.h
)

target_compile_definitions(materialsip_core PRIVATE MATERIALSIP_CORE_EXPORTS)
target_link_libraries(materialsip_core PRIVATE ${MATERIALSIPS_PJ_TARGET})

if(WIN32)
  target_link_libraries(materialsip_core PRIVATE
    ws2_32
    ole32
    oleaut32
    uuid
    winmm
    dsound
    secur32
    crypt32
    iphlpapi
    avrt
  )
elseif(ANDROID)
  target_link_libraries(materialsip_core PRIVATE
    log
    android
    OpenSLES
    ${CMAKE_DL_LIBS}
    m
  )
  # Android 15+ 16 KB page-size alignment requirement.
  target_link_options(materialsip_core PRIVATE
    -Wl,-z,max-page-size=16384
  )
elseif(UNIX)
  find_package(Threads REQUIRED)
  target_link_libraries(materialsip_core PRIVATE
    Threads::Threads
    ${CMAKE_DL_LIBS}
    m
  )
endif()

set(_msip_build_smoke_default ON)
if(ANDROID)
  set(_msip_build_smoke_default OFF)
endif()
option(MATERIALSIPS_BUILD_SMOKE "Build native C++ smoke test executable" ${_msip_build_smoke_default})
if(MATERIALSIPS_BUILD_SMOKE)
  add_executable(materialsip_core_smoke smoke_test.cpp)
  target_link_libraries(materialsip_core_smoke PRIVATE materialsip_core)
  if(UNIX AND NOT APPLE)
    set_target_properties(materialsip_core_smoke PROPERTIES
      BUILD_RPATH "$ORIGIN"
    )
  endif()
endif()

include(GNUInstallDirs)
install(TARGETS materialsip_core
  LIBRARY DESTINATION "${CMAKE_INSTALL_LIBDIR}"
  RUNTIME DESTINATION "${CMAKE_INSTALL_BINDIR}"
)
install(FILES materialsip_core.h
  DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}"
)
