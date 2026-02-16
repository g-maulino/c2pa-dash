cmake_minimum_required(VERSION 3.10)
project(DashC2PASigner)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

# Trouver la librairie C2PA
find_library(C2PA_LIBRARY NAMES c2pa)
find_path(C2PA_INCLUDE_DIR NAMES c2pa.h)

if(NOT C2PA_LIBRARY)
    message(FATAL_ERROR "C2PA library not found. Please install libc2pa-dev")
endif()

if(NOT C2PA_INCLUDE_DIR)
    message(FATAL_ERROR "C2PA headers not found. Please install libc2pa-dev")
endif()

include_directories(${C2PA_INCLUDE_DIR})

# Exécutable principal
add_executable(dash_c2pa_signer dash_c2pa_signer.cpp)

# Lier la librairie C2PA
target_link_libraries(dash_c2pa_signer ${C2PA_LIBRARY} stdc++fs)

# Installation
install(TARGETS dash_c2pa_signer DESTINATION bin)

# Messages d'information
message(STATUS "C2PA library: ${C2PA_LIBRARY}")
message(STATUS "C2PA include: ${C2PA_INCLUDE_DIR}")
