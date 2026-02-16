/**
 * MPEG-DASH C2PA Signer
 * 
 * This program authenticate a content using C2PA.
 * Taking an input folder with MPEG-DASH content inside as parameter
 * Signed files are generated in sub-folder 'c2pa-out/'.
 * 
 * Compilation:
 * g++ -std=c++17 dash_c2pa_signer.cpp -o dash_c2pa_signer -lc2pa -lstdc++fs
 * 
 * Usage:
 * ./dash_c2pa_signer /path/to/dash/folder
 */

#include <iostream>
#include <filesystem>
#include <vector>
#include <string>
#include <fstream>
#include <cstring>
#include <cstdlib>

#define OUTDIR "/c2pa-out"


// Headers C2PA
extern "C" {
    #include <c2pa.h>
}

namespace fs = std::filesystem;

class DashC2PASigner {
private:
    fs::path inputDir;
    fs::path outputDir;
    
    // Signing credentials
    struct SigningInfo {
        const char* cert_path;
        const char* private_key_path;
        const char* algorithm;
    };
    
    SigningInfo signingInfo;
    
public:
    DashC2PASigner(const std::string& input_path) 
        : inputDir(input_path), outputDir(input_path + OUTDIR) {
        
        // Signing Configuration
        signingInfo.cert_path = "cert.pem";
        signingInfo.private_key_path = "private_key.pem";
        signingInfo.algorithm = "es256"; // or "ps256", "ps384", "ps512", "ed25519"
    }
    
    bool initialize() {
        // Check input dir does exist
        if (!fs::exists(inputDir)) {
            std::cerr << "[Error] Folder " << inputDir << " does not exist" << std::endl;
            return false;
        }
        
        // Create output folder
        try {
            fs::create_directories(outputDir);
            std::cout << "Output folder created: " << outputDir << std::endl;
        } catch (const fs::filesystem_error& e) {
            std::cerr << "[Error] Cannot create folder: " << e.what() << std::endl;
            return false;
        }
        
        return true;
    }
    
    /**
     * Create a C2PA manifest for the content
     */
    std::string createManifest() {
        // Minimal JSON Manifest for C2PA
        std::string manifest = R"({
            "claim_generator": "DASH C2PA Signer v1.0",
            "format": "application/dash+xml",
            "title": "Authenticated MPEG-DASH Content",
            "assertions": [
                {
                    "label": "c2pa.actions",
                    "data": {
                        "actions": [
                            {
                                "action": "c2pa.created",
                                "when": ")" + getCurrentTimestamp() + R"(",
                                "softwareAgent": "DASH C2PA Signer"
                            }
                        ]
                    }
                },
                {
                    "label": "c2pa.hash.data",
                    "data": {
                        "name": "jumbf manifest",
                        "alg": "sha256"
                    }
                }
            ]
        })";
        
        return manifest;
    }
    
    /**
     * Get ISO 8601 format timestamp
     */
    std::string getCurrentTimestamp() {
        time_t now = time(nullptr);
        char buf[80];
        strftime(buf, sizeof(buf), "%Y-%m-%dT%H:%M:%SZ", gmtime(&now));
        return std::string(buf);
    }
    
    /**
     * Sign individual file
     */
    bool signFile(const fs::path& inputFile, const fs::path& outputFile) {
        std::cout << "Signing: " << inputFile.filename() << std::endl;
        
        // Init c2pa lib
        C2paError* error = nullptr;
        
        // Create manifest
        std::string manifestJson = createManifest();
        
        // Create signature builder
        C2paSignerInfo* signer = c2pa_signer_info_create(
            signingInfo.algorithm,
            signingInfo.cert_path,
            signingInfo.private_key_path,
            &error
        );
        
        if (error != nullptr) {
            std::cerr << "[Error] Signer creation: " 
                      << c2pa_error_message(error) << std::endl;
            c2pa_error_release(error);
            return false;
        }
        
        // Create builder
        C2paBuilder* builder = c2pa_builder_from_json(manifestJson.c_str(), &error);
        
        if (error != nullptr) {
            std::cerr << "[Error] Builder creation: " 
                      << c2pa_error_message(error) << std::endl;
            c2pa_error_release(error);
            c2pa_signer_info_release(signer);
            return false;
        }
        
        // Open source file
        std::ifstream input(inputFile, std::ios::binary);
        if (!input) {
            std::cerr << "[Error] opening " << inputFile << std::endl;
            c2pa_builder_release(builder);
            c2pa_signer_info_release(signer);
            return false;
        }
        
        // Get file size
        input.seekg(0, std::ios::end);
        size_t fileSize = input.tellg();
        input.seekg(0, std::ios::beg);
        
        // Read file content
        std::vector<uint8_t> sourceData(fileSize);
        input.read(reinterpret_cast<char*>(sourceData.data()), fileSize);
        input.close();
        
        // Set the MIME fmt
        std::string format;
        std::string ext = inputFile.extension().string();
        if (ext == ".mpd") {
            format = "application/dash+xml";
        } else if (ext == ".mp4" || ext == ".m4s") {
            format = "video/mp4";
        } else {
            format = "application/octet-stream";
        }
        
        // Sign
        uint8_t* output_data = nullptr;
        size_t output_size = 0;
        
        error = nullptr;
        c2pa_builder_sign(
            builder,
            format.c_str(),
            sourceData.data(),
            fileSize,
            signer,
            &output_data,
            &output_size,
            &error
        );
        
        if (error != nullptr) {
            std::cerr << "[Error] While signing: " 
                      << c2pa_error_message(error) << std::endl;
            c2pa_error_release(error);
            c2pa_builder_release(builder);
            c2pa_signer_info_release(signer);
            return false;
        }
        
        // Write output file
        std::ofstream output(outputFile, std::ios::binary);
        if (!output) {
            std::cerr << "[Error] creating " << outputFile << std::endl;
            c2pa_buffer_release(output_data);
            c2pa_builder_release(builder);
            c2pa_signer_info_release(signer);
            return false;
        }
        
        output.write(reinterpret_cast<const char*>(output_data), output_size);
        output.close();
        
        std::cout << "  Signed file: " << outputFile.filename() << 
                     " (" << output_size << " bytes)" << std::endl;
        
        // Release resources
        c2pa_buffer_release(output_data);
        c2pa_builder_release(builder);
        c2pa_signer_info_release(signer);
        
        return true;
    }
    
    /**
     * Copy unsigned files (non media)
     */
    bool copyFile(const fs::path& inputFile, const fs::path& outputFile) {
        try {
            fs::copy_file(inputFile, outputFile, fs::copy_options::overwrite_existing);
            std::cout << "Copying: " << inputFile.filename() << std::endl;
            return true;
        } catch (const fs::filesystem_error& e) {
            std::cerr << "[Error] while copying " << inputFile << ": " 
                      << e.what() << std::endl;
            return false;
        }
    }
    
    /**
     * Process all files from input folder
     */
    bool processAllFiles() {
        std::vector<fs::path> filesToSign;
        std::vector<fs::path> filesToCopy;
        
        for (const auto& entry : fs::directory_iterator(inputDir)) {
            if (entry.is_regular_file()) {
                std::string ext = entry.path().extension().string();
                
                // File to sign
                if (ext == ".mpd" || ext == ".mp4" || ext == ".m4s" || ext == ".m4v" || ext == ".m4a") {
                    filesToSign.push_back(entry.path());
                }
                // Others
                else {
                    filesToCopy.push_back(entry.path());
                }
            }
        }
        
        std::cout << "\n=== Files found ===" << std::endl;
        std::cout << "File to sign: " << filesToSign.size() << std::endl;
        std::cout << "Other files: " << filesToCopy.size() << std::endl;
        std::cout << std::endl;
        
        // Sign
        std::cout << "=== Signing files ===" << std::endl;
        int successCount = 0;
        for (const auto& file : filesToSign) {
            fs::path outputFile = outputDir / file.filename();
            if (signFile(file, outputFile)) {
                successCount++;
            }
        }
        
        // Copy other files
        std::cout << "\n=== Copy other files ===" << std::endl;
        for (const auto& file : filesToCopy) {
            fs::path outputFile = outputDir / file.filename();
            copyFile(file, outputFile);
        }
        
        std::cout << "\n=== Summary ===" << std::endl;
        std::cout << "Successfully signed files: " << successCount << "/" << filesToSign.size() << std::endl;
        std::cout << "Into: " << outputDir << std::endl;
        
        return successCount == filesToSign.size();
    }
};

int main(int argc, char* argv[]) {
    std::cout << "=== MPEG-DASH C2PA Signer ===" << std::endl;
    std::cout << std::endl;
    
    if (argc != 2) {
        std::cerr << "Usage: " << argv[0] << " <dash folder>" << std::endl;
        std::cerr << std::endl;
        std::cerr << "Example:" << std::endl;
        std::cerr << "  " << argv[0] << " /path/to/dash/content" << std::endl;
        return 1;
    }
    
    std::string inputPath = argv[1];
    
    DashC2PASigner signer(inputPath);
    
    if (!signer.initialize()) {
        return 1;
    }
    
    if (!signer.processAllFiles()) {
        std::cerr << "\nError file proceeding to content signing" << std::endl;
        return 1;
    }
    
    std::cout << "\n Processing success" << std::endl;
    return 0;
}
