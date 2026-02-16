#!/bin/bash

echo "=== Create test DASH content ==="
echo ""

TEST_DIR="test_dash_content"
mkdir -p "$TEST_DIR"

echo "Create in $TEST_DIR/"

# MPD
cat > "$TEST_DIR/manifest.mpd" << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<MPD xmlns="urn:mpeg:dash:schema:mpd:2011" type="static" mediaPresentationDuration="PT10S">
  <Period>
    <AdaptationSet mimeType="video/mp4" codecs="avc1.4d401f" width="1920" height="1080">
      <Representation id="video" bandwidth="5000000">
        <SegmentTemplate initialization="init-video.mp4" media="seg-vid$Number$.mp4" startNumber="1" duration="2"/>
      </Representation>
    </AdaptationSet>
    <AdaptationSet mimeType="audio/mp4" codecs="mp4a.40.2">
      <Representation id="audio" bandwidth="128000">
        <SegmentTemplate initialization="init-audio.mp4" media="seg-aud$Number$.mp4" startNumber="1" duration="2"/>
      </Representation>
    </AdaptationSet>
  </Period>
</MPD>
EOF

echo "MPD manifest created"

# Minimal fmp4 segment files

create_fake_mp4() {
    local filename=$1
    local type=$2
    
    # Header ftyp (file type box)
    printf '\x00\x00\x00\x20' > "$filename"  # size
    printf 'ftyp' >> "$filename"              # type
    printf 'iso5' >> "$filename"              # major brand
    printf '\x00\x00\x00\x01' >> "$filename"  # minor version
    printf 'iso5dash' >> "$filename"          # compatible brands
    
    # Box moov (movie header)
    printf '\x00\x00\x00\x28' >> "$filename"  # size
    printf 'moov' >> "$filename"              # type
    
    # Box mvhd (movie header)
    printf '\x00\x00\x00\x20' >> "$filename"  # size
    printf 'mvhd' >> "$filename"              # type
    printf '\x00\x00\x00\x00' >> "$filename"  # version + flags
    printf '\x00\x00\x00\x00' >> "$filename"  # creation time
    printf '\x00\x00\x00\x00' >> "$filename"  # modification time
    printf '\x00\x00\x03\xe8' >> "$filename"  # timescale (1000)
    printf '\x00\x00\x27\x10' >> "$filename"  # duration (10000 = 10s)
    
    # add random data
    dd if=/dev/urandom bs=1024 count=50 >> "$filename" 2>/dev/null
}

# Init segment
echo "  Create init-video.mp4..."
create_fake_mp4 "$TEST_DIR/init-video.mp4" "video"
echo "  init-video.mp4 created"

echo "  Create init-audio.mp4..."
create_fake_mp4 "$TEST_DIR/init-audio.mp4" "audio"
echo "  init-audio.mp4 created"

# Video segments
for i in {1..5}; do
    echo "  Create seg-vid0$i.mp4..."
    create_fake_mp4 "$TEST_DIR/seg-vid0$i.mp4" "video"
done
echo "  5 video segments created"

# Audio segments
for i in {1..5}; do
    echo "  Ceate seg-aud0$i.mp4..."
    create_fake_mp4 "$TEST_DIR/seg-aud0$i.mp4" "audio"
done
echo "  5 audio segments created"

# Add test file
cat > "$TEST_DIR/README.txt" << 'EOF'
This is a fake content for tests
EOF
echo " README.txt created"

echo ""
echo "=== Test folder ==="
ls -lh "$TEST_DIR/"

echo ""
echo "=== Ready for the test ==="
echo ""
echo "To start run:"
echo ""
if [ -f "build/dash_c2pa_signer" ]; then
    echo "  ./build/dash_c2pa_signer $TEST_DIR"
elif [ -f "dash_c2pa_signer" ]; then
    echo "  ./dash_c2pa_signer $TEST_DIR"
else
    echo "  Need to compile first ./build.sh"
fi

