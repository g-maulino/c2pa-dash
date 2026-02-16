#!/bin/bash

# C2PA test certificates generation

echo "=== Generate C2PA test certificates ==="
echo ""
echo "WARNING: These certs are only for TEST!"
echo ""

# OpenSSL check
if ! command -v openssl &> /dev/null; then
    echo "[error]: OpenSSL is missing"
    echo "Install: sudo apt-get install openssl"
    exit 1
fi

# Select algorithm
echo "Please select signature algorithm:"
echo "1) ES256 (ECDSA P-256) - Recommanded"
echo "2) PS256 (RSA-PSS 2048)"
echo "3) PS384 (RSA-PSS 3072)"
echo "4) PS512 (RSA-PSS 4096)"
echo "5) Ed25519 (EdDSA)"
echo ""
read -p "Choice [1-5]: " choice

case $choice in
    1)
        echo ""
        echo "Generate key pair ES256 (ECDSA P-256)..."
        openssl ecparam -name prime256v1 -genkey -noout -out private_key.pem
        algorithm="ES256"
        ;;
    2)
        echo ""
        echo "Generate key pair RSA 2048 bits..."
        openssl genrsa -out private_key.pem 2048
        algorithm="PS256"
        ;;
    3)
        echo ""
        echo "Generate key pair RSA 3072 bits..."
        openssl genrsa -out private_key.pem 3072
        algorithm="PS384"
        ;;
    4)
        echo ""
        echo "Generate key pair RSA 4096 bits..."
        openssl genrsa -out private_key.pem 4096
        algorithm="PS512"
        ;;
    5)
        echo ""
        echo "Generate key pair Ed25519..."
        openssl genpkey -algorithm Ed25519 -out private_key.pem
        algorithm="Ed25519"
        ;;
    *)
        echo "Invalid choice"
        exit 1
        ;;
esac

echo "  Private key generated: private_key.pem"

# Certificate info
echo ""
echo "Certificat info (press [Enter] for default value):"
read -p "Contry (C) [FR]: " country
country=${country:-FR}

read -p "State/Region (ST) [PACA]: " state
state=${state:-PACA}

read -p "City (L) [Aubagne]: " locality
locality=${locality:-Aubagne}

read -p "Organisation (O) [Test Organization]: " organization
organization=${organization:-Test Organization}

read -p "Name (CN) [DASH BYTESTREAM SIGNER]: " common_name
common_name=${common_name:-DASH BYTESTREAM SIGNER}

read -p "Valid for [365]: " days
days=${days:-365}

echo ""
echo "Self-signed cert generation..."

openssl req -new -x509 -key private_key.pem -out cert.pem -days $days \
    -subj "/C=$country/ST=$state/L=$locality/O=$organization/CN=$common_name"

if [ $? -eq 0 ]; then
    echo "  Certificate generated: cert.pem"
else
    echo "  [Error] certificate geneeration"
    exit 1
fi

echo ""
echo "=== Summary ==="
echo "Algorithm: $algorithm"
echo "Private key: private_key.pem"
echo "Certificate: cert.pem"
echo "Valid for: $days days"
echo ""

echo "=== Certificate info ==="
openssl x509 -in cert.pem -text -noout | grep -A 2 "Subject:"
openssl x509 -in cert.pem -text -noout | grep -A 2 "Validity"

echo ""
echo "=== Check ==="
openssl x509 -in cert.pem -noout -text > /dev/null 2>&1
if [ $? -eq 0 ]; then
    echo "Cert is valid"
else
    echo "Cert is invalid"
fi

# Define permissions
chmod 600 private_key.pem
chmod 644 cert.pem

echo ""
echo "Certificates generated succesfully!"

