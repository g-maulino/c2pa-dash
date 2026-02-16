# MPEG-DASH C2PA Signer

C++ implementation of an MPEG-DASH content authenticator (fmp4 format) using the C2PA (Content Authenticity Initiative) library. 
Equivalent to c2patool but without having to script.

## Features

-  Signing of DASH files (MPD, MP4, M4S, M4V, M4A)
-  Support for customizable C2PA manifests

## Prerequisites

### Installing the C2PA Library

``` bash
# Clone the C2PA C repo
git clone https://github.com/contentauth/c2pa-c.git
cd c2pa-c

# Install dependencies
sudo apt-get update
sudo apt-get install -y cmake build-essential libssl-dev

# Build and install
mkdir build && cd build
cmake ..
make
sudo make install

# Update library cache
sudo ldconfig
```

### Building the Project

``` bash
# Simple method using the provided script
./build.sh

# OR manual method with CMake
mkdir build && cd build
cmake ..
make

# OR direct compilation with g++
g++ -std=c++17 dash_c2pa_signer.cpp -o dash_c2pa_signer -lc2pa -lstdc++fs
```

## Certificate Preparation

To sign files, you must have:

1.  **An X.509 certificate** (cert.pem)\
2.  **A private key** (private_key.pem)

### Creating Test Certificates

``` bash
# Generate an ES256 (ECDSA) private key
openssl ecparam -name prime256v1 -genkey -noout -out private_key.pem

# Create a self-signed certificate
openssl req -new -x509 -key private_key.pem -out cert.pem -days 365 \
  -subj "/C=FR/ST=PACA/L=Aubagne/O=MyOrg/CN=DASH Signer"

# For an RSA certificate (PS256, PS384, PS512)
# openssl genrsa -out private_key.pem 2048
# openssl req -new -x509 -key private_key.pem -out cert.pem -days 365
```

**Important**: Place `cert.pem` and `private_key.pem` in the same
directory as the executable.

## Usage

### Source Folder Structure

Your DASH folder should contain your files, for example:

    /path/to/dash/content/
    ├── manifest.mpd
    ├── init-video.mp4
    ├── init-audio.mp4
    ├── seg-vid01.mp4
    ├── seg-vid02.mp4
    ├── seg-vid03.mp4
    ├── seg-aud01.mp4
    ├── seg-aud02.mp4
    └── seg-aud03.mp4

### Run

``` bash
./dash_c2pa_signer /path/to/dash/content
```

### Output

The signed files will be generated in:

    /path/to/dash/content/c2pa-out/
    ├── manifest.mpd
    ├── init-video.mp4
    ├── init-audio.mp4
    ├── seg-vid01.mp4
    ├── seg-vid02.mp4
    ├── seg-vid03.mp4
    ├── seg-aud01.mp4
    ├── seg-aud02.mp4
    └── seg-aud03.mp4

Each file will contain embedded C2PA metadata.


## Verifying Signed Files

To verify that a file has been properly signed:

``` bash
# Use the c2patool utility
c2patool manifest.mpd

# Or for a video segment
c2patool seg-vid01.mp4
```

## Known Limitations

1.  Files must be in fmp4 (fragmented MP4) format
2.  Certificate paths are currently hardcoded (to be adapted)
3.  A single C2PA manifest is used for all files 

## Possible Improvements

-   [ ] Signing with a timestamp authority
-   [ ] Support for multiple signers
-   [ ] Add custom assertions (creator, license, etc.)
-   [ ] Validate files before signing
-   [ ] Richer command-line interface (options --cert, --key, etc.)

## Resources

-   [C2PA
    Specification](https://c2pa.org/specifications/specifications/1.3/specs/C2PA_Specification.html)
-   [C2PA C Library](https://github.com/contentauth/c2pa-c)
-   [Content Authenticity Initiative](https://contentauthenticity.org/)
-   [MPEG-DASH ISO/IEC 23009-1](https://www.iso.org/standard/79329.html)

## Support

For questions about: - **C2PA**:
https://github.com/contentauth/c2pa-c/issues - **MPEG-DASH**: See the
ISO/IEC 23009-1 specification
