CXX = g++
CXXFLAGS = -std=c++17 -Wall -Wextra
LDFLAGS = -lc2pa -lstdc++fs

TARGET = dash_c2pa_signer
SOURCE = dash_c2pa_signer.cpp

# C2PA path
C2PA_INCLUDE = $(shell find /usr/include /usr/local/include -name c2pa.h -exec dirname {} \; 2>/dev/null | head -n 1)
C2PA_LIB = $(shell find /usr/lib /usr/local/lib -name libc2pa.so -exec dirname {} \; 2>/dev/null | head -n 1)

ifneq ($(C2PA_INCLUDE),)
    CXXFLAGS += -I$(C2PA_INCLUDE)
endif

ifneq ($(C2PA_LIB),)
    LDFLAGS += -L$(C2PA_LIB)
endif

.PHONY: all clean test certificates help

all: info $(TARGET)
	@echo ""
	@echo "compiling done!"
	@echo "executable: ./$(TARGET)"
	@echo ""
	@echo "Usage: ./$(TARGET) <folder>"
	@echo "Example: ./$(TARGET) test_dash_content"

$(TARGET): $(SOURCE)
	@echo "compiling $(SOURCE)..."
	$(CXX) $(CXXFLAGS) -o $(TARGET) $(SOURCE) $(LDFLAGS)

info:
	@echo "=== Compilation configuration ==="
	@echo "Compiler: $(CXX)"
	@echo "C++ Flags: $(CXXFLAGS)"
	@echo "Linker Flags: $(LDFLAGS)"
ifneq ($(C2PA_INCLUDE),)
	@echo "C2PA Include: $(C2PA_INCLUDE)"
else
	@echo "C2PA Include: Not detected (using default paths)"
endif
ifneq ($(C2PA_LIB),)
	@echo "C2PA Library: $(C2PA_LIB)"
else
	@echo "C2PA Library: Not detected (using default paths)"
endif
	@echo ""

clean:
	@echo "Cleaning..."
	rm -f $(TARGET)
	rm -rf build
	rm -rf test_dash_content/c2pa-out
	@echo "Cleaning done"

test: all
	@echo ""
	@echo "=== Create test data  ==="
	./create_test_data.sh
	@echo ""
	@echo "To run the test:"
	@echo "  ./$(TARGET) test_dash_content"

certificates:
	@echo "Generate test certs..."
	./generate_certificates.sh

help:
	@echo "=== DASH C2PA Signer - Makefile ==="
	@echo ""
	@echo "Commands:"
	@echo "  make          - Compile"
	@echo "  make clean    - Clean-up generated files"
	@echo "  make test     - Create test data"
	@echo "  make certificates - Create test certs"
	@echo "  make help     - Help"
	@echo ""
	@echo "Before first use:"
	@echo "  1. make certificates"
	@echo "  2. make"
	@echo "  3. make test (only for test)"
	@echo "  4. ./$(TARGET) test_dash_content"
	@echo ""
	@echo "C2PA installation:"
	@echo "  git clone https://github.com/contentauth/c2pa-c.git"
	@echo "  cd c2pa-c && mkdir build && cd build"
	@echo "  cmake .. && make && sudo make install"
	@echo "  sudo ldconfig"
