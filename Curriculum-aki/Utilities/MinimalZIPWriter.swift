import Foundation

/// A minimal ZIP writer that creates ZIP archives using the STORE method (no compression).
/// Designed for generating .xlsx files which are small enough that compression is unnecessary.
struct MinimalZIPWriter {

    // MARK: - ZIP Constants

    private static let localFileHeaderSignature: UInt32 = 0x04034B50
    private static let centralDirectoryHeaderSignature: UInt32 = 0x02014B50
    private static let endOfCentralDirectorySignature: UInt32 = 0x06054B50
    /// Version needed to extract (2.0).
    private static let versionNeeded: UInt16 = 20
    /// Version made by (2.0, MS-DOS).
    private static let versionMadeBy: UInt16 = 20
    /// Compression method: STORE (no compression).
    private static let compressionMethod: UInt16 = 0
    /// General purpose bit flag: UTF-8 filenames.
    private static let utf8Flag: UInt16 = 0x0800

    // MARK: - Public API

    /// Create a ZIP file from a dictionary of `[filename: data]`.
    /// - Parameters:
    ///   - files: A dictionary mapping file paths within the archive to their data.
    ///   - url: The destination URL for the ZIP file.
    /// - Throws: File I/O errors.
    static func createZIP(files: [String: Data], to url: URL) throws {
        // Ensure files are in a deterministic order for reproducible output.
        let sortedFiles = files.sorted { $0.key < $1.key }

        var localData = Data()
        var centralDirectoryData = Data()
        var offsets: [UInt32] = []

        for (filename, fileData) in sortedFiles {
            let filenameData = Data(filename.utf8)
            let crc32 = Self.computeCRC32(fileData)
            let currentOffset = UInt32(localData.count)
            offsets.append(currentOffset)

            // MARK: Local file header

            var localHeader = Data()
            localHeader.appendUInt32LE(Self.localFileHeaderSignature)
            localHeader.appendUInt16LE(Self.versionNeeded)
            localHeader.appendUInt16LE(Self.utf8Flag)
            localHeader.appendUInt16LE(Self.compressionMethod)
            // Last mod file time.
            localHeader.appendUInt16LE(0x0000)
            // Last mod file date.
            localHeader.appendUInt16LE(0x0000)
            localHeader.appendUInt32LE(crc32)
            // Compressed size (same as uncompressed for STORE).
            localHeader.appendUInt32LE(UInt32(fileData.count))
            // Uncompressed size.
            localHeader.appendUInt32LE(UInt32(fileData.count))
            // File name length.
            localHeader.appendUInt16LE(UInt16(filenameData.count))
            // Extra field length.
            localHeader.appendUInt16LE(0)
            localHeader.append(filenameData)

            localData.append(localHeader)
            localData.append(fileData)

            // MARK: Central directory entry

            var centralEntry = Data()
            centralEntry.appendUInt32LE(Self.centralDirectoryHeaderSignature)
            centralEntry.appendUInt16LE(Self.versionMadeBy)
            centralEntry.appendUInt16LE(Self.versionNeeded)
            centralEntry.appendUInt16LE(Self.utf8Flag)
            centralEntry.appendUInt16LE(Self.compressionMethod)
            centralEntry.appendUInt16LE(0x0000)
            centralEntry.appendUInt16LE(0x0000)
            centralEntry.appendUInt32LE(crc32)
            centralEntry.appendUInt32LE(UInt32(fileData.count))
            centralEntry.appendUInt32LE(UInt32(fileData.count))
            centralEntry.appendUInt16LE(UInt16(filenameData.count))
            // Extra field length.
            centralEntry.appendUInt16LE(0)
            // File comment length.
            centralEntry.appendUInt16LE(0)
            // Disk number start.
            centralEntry.appendUInt16LE(0)
            // Internal file attributes.
            centralEntry.appendUInt16LE(0)
            // External file attributes.
            centralEntry.appendUInt32LE(0)
            // Relative offset of local header.
            centralEntry.appendUInt32LE(currentOffset)
            centralEntry.append(filenameData)

            centralDirectoryData.append(centralEntry)
        }

        // MARK: Assemble ZIP

        let centralDirectoryOffset = UInt32(localData.count)

        var endRecord = Data()
        endRecord.appendUInt32LE(Self.endOfCentralDirectorySignature)
        // Disk number.
        endRecord.appendUInt16LE(0)
        // Disk where central directory starts.
        endRecord.appendUInt16LE(0)
        // Number of central directory records on this disk.
        endRecord.appendUInt16LE(UInt16(sortedFiles.count))
        // Total number of central directory records.
        endRecord.appendUInt16LE(UInt16(sortedFiles.count))
        // Size of central directory.
        endRecord.appendUInt32LE(UInt32(centralDirectoryData.count))
        // Offset of start of central directory.
        endRecord.appendUInt32LE(centralDirectoryOffset)
        // Comment length.
        endRecord.appendUInt16LE(0)

        var zipData = Data()
        zipData.append(localData)
        zipData.append(centralDirectoryData)
        zipData.append(endRecord)

        try zipData.write(to: url, options: .atomic)
    }

    // MARK: - CRC32

    /// Compute CRC32 checksum using the standard polynomial (0xEDB88320 reflected).
    private static func computeCRC32(_ data: Data) -> UInt32 {
        var table = [UInt32](repeating: 0, count: 256)
        for i: UInt32 in 0..<256 {
            var crc = i
            for _ in 0..<8 {
                if crc & 1 != 0 {
                    crc = (crc >> 1) ^ 0xEDB88320
                } else {
                    crc >>= 1
                }
            }
            table[Int(i)] = crc
        }

        var crc: UInt32 = 0xFFFFFFFF
        for byte in data {
            let index = Int((crc ^ UInt32(byte)) & 0xFF)
            crc = (crc >> 8) ^ table[index]
        }
        return crc ^ 0xFFFFFFFF
    }
}

// MARK: - Data Extension for Little-Endian Writing

private extension Data {
    mutating func appendUInt16LE(_ value: UInt16) {
        var le = value.littleEndian
        Swift.withUnsafeBytes(of: &le) { buffer in
            append(contentsOf: buffer)
        }
    }

    mutating func appendUInt32LE(_ value: UInt32) {
        var le = value.littleEndian
        Swift.withUnsafeBytes(of: &le) { buffer in
            append(contentsOf: buffer)
        }
    }
}
