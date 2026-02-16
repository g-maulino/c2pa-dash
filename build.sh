#!/bin/bash

# Build DASH C2PA Signer

echo "=== DASH C2PA Signer - Build Script ==="
echo ""

# Need CMake
if ! command -v cmake &> /dev/null; then
    echo "[error]: cmake is missing "
    echo "Install: sudo apt-get install cmake"
    exit 1
fi

echo "Try 1: CMake"
echo "------------"
mkdir -p build
cd build
cmake ..
make
cd ..

if [ -f "build/dash_c2pa_signer" ]; then
    echo ""
    echo "CMake compile success!"
    echo "Executable: ./build/dash_c2pa_signer"
else
    echo ""
    echo "CMake compilation failure, trying with g++..."
    echo ""
    
    echo "Try 2: Compile with g++"
    echo "-----------------------"
    g++ -std=c++17 dash_c2pa_signer.cpp -o dash_c2pa_signer -lc2pa -lstdc++fs
    
    if [ -f "dash_c2pa_signer" ]; then
        echo ""
        echo "g++ compile success!"
        echo "Executable: ./dash_c2pa_signer"
    else
        echo ""
        echo "g++ compilation failure"
        echo ""
        echo "Check C2PA library is installed:"
        echo "  - Headers: /usr/include/c2pa.h or /usr/local/include/c2pa.h"
        echo "  - Librairy: libc2pa.so in /usr/lib or /usr/local/lib"
        exit 1
    fi
fi

echo ""
echo "=== Usage ==="
echo ""
echo "Usage:"
if [ -f "build/dash_c2pa_signer" ]; then
    echo "  ./build/dash_c2pa_signer /path/to/dash/folder"
else
    echo "  ./dash_c2pa_signer /path/to/dash/folder"
fi
echo ""
echo "Input folder need to have DASH files:"
echo "  - manifest.mpd"
echo "  - init-video.mp4, init-audio.mp4"
echo "  - seg-vid01.mp4, seg-aud01.mp4, etc."

