cmake_minimum_required(VERSION 3.25)
project(materialsip_core LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

if(MSVC)
  add_compile_options(/MP)
endif()

# Locate pre-installed pjproject (built via scripts/build_native.ps1)
find_package(Pj CONFIG REQUIRED)

add_library(materialsip_core SHARED
  materialsip_core.cpp
  materialsip_core.h
)

target_compile_definitions(materialsip_core PRIVATE MATERIALSIP_CORE_EXPORTS)
target_link_libraries(materialsip_core PRIVATE Pj::pjsua2)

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
endif()

add_executable(materialsip_core_smoke smoke_test.cpp)
target_link_libraries(materialsip_core_smoke PRIVATE materialsip_core)
