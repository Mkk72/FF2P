cmake_minimum_required(VERSION 3.22)

project(FF2PSystemInfoBridge LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 23)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)
set(CMAKE_MSVC_RUNTIME_LIBRARY "MultiThreaded$<$<CONFIG:Debug>:Debug>")

if(NOT HWINFO_SOURCE_DIR)
  message(FATAL_ERROR "Pass -DHWINFO_SOURCE_DIR=<path to lfreist/hwinfo checkout>")
endif()

set(BUILD_EXAMPLES OFF CACHE BOOL "" FORCE)
set(BUILD_TESTING OFF CACHE BOOL "" FORCE)
set(HWINFO_STATIC ON CACHE BOOL "" FORCE)
set(HWINFO_SHARED OFF CACHE BOOL "" FORCE)
set(HWINFO_GPU_BACKENDS OFF CACHE BOOL "" FORCE)

add_subdirectory("${HWINFO_SOURCE_DIR}" "${CMAKE_CURRENT_BINARY_DIR}/hwinfo" EXCLUDE_FROM_ALL)

add_library(FF2PSystemInfo SHARED SystemInfoBridge.cpp)
target_compile_features(FF2PSystemInfo PRIVATE cxx_std_23)
target_include_directories(FF2PSystemInfo PRIVATE
  "${HWINFO_SOURCE_DIR}/include"
  "${HWINFO_SOURCE_DIR}/src"
  "${HWINFO_SOURCE_DIR}/third_party")
target_link_libraries(FF2PSystemInfo PRIVATE
  lfreist-hwinfo::hwinfo
  wbemuuid
  ole32
  oleaut32)
set_target_properties(FF2PSystemInfo PROPERTIES
  PREFIX ""
  OUTPUT_NAME "FF2PSystemInfo"
  RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}"
  RUNTIME_OUTPUT_DIRECTORY_RELEASE "${CMAKE_BINARY_DIR}/Release")
