import Foundation

enum ZipStore {
    static func archive(files: [String: Data]) -> Data {
        var local = Data()
        var central = Data()
        var offset: UInt32 = 0
        let sorted = files.keys.sorted()
        for name in sorted {
            guard let payload = files[name] else { continue }
            let nameData = Data(name.utf8)
            let crc = crc32(payload)
            var localHeader = Data()
            localHeader.append(contentsOf: [0x50, 0x4b, 0x03, 0x04])
            localHeader.append(u16(20))
            localHeader.append(u16(0))
            localHeader.append(u16(0))
            localHeader.append(u16(0))
            localHeader.append(u16(0))
            localHeader.append(u32(crc))
            localHeader.append(u32(UInt32(payload.count)))
            localHeader.append(u32(UInt32(payload.count)))
            localHeader.append(u16(UInt16(nameData.count)))
            localHeader.append(u16(0))
            localHeader.append(nameData)
            localHeader.append(payload)

            var centralHeader = Data()
            centralHeader.append(contentsOf: [0x50, 0x4b, 0x01, 0x02])
            centralHeader.append(u16(20))
            centralHeader.append(u16(20))
            centralHeader.append(u16(0))
            centralHeader.append(u16(0))
            centralHeader.append(u16(0))
            centralHeader.append(u16(0))
            centralHeader.append(u32(crc))
            centralHeader.append(u32(UInt32(payload.count)))
            centralHeader.append(u32(UInt32(payload.count)))
            centralHeader.append(u16(UInt16(nameData.count)))
            centralHeader.append(u16(0))
            centralHeader.append(u16(0))
            centralHeader.append(u16(0))
            centralHeader.append(u16(0))
            centralHeader.append(u32(0))
            centralHeader.append(u32(offset))
            centralHeader.append(nameData)

            offset += UInt32(localHeader.count)
            local.append(localHeader)
            central.append(centralHeader)
        }

        var end = Data()
        end.append(contentsOf: [0x50, 0x4b, 0x05, 0x06])
        end.append(u16(0))
        end.append(u16(0))
        end.append(u16(UInt16(sorted.count)))
        end.append(u16(UInt16(sorted.count)))
        end.append(u32(UInt32(central.count)))
        end.append(u32(UInt32(local.count)))
        end.append(u16(0))

        var out = Data()
        out.append(local)
        out.append(central)
        out.append(end)
        return out
    }

    private static func u16(_ value: UInt16) -> Data {
        var v = value.littleEndian
        return Data(bytes: &v, count: 2)
    }

    private static func u32(_ value: UInt32) -> Data {
        var v = value.littleEndian
        return Data(bytes: &v, count: 4)
    }

    private static func crc32(_ data: Data) -> UInt32 {
        var crc: UInt32 = 0xffffffff
        for byte in data {
            crc ^= UInt32(byte)
            for _ in 0..<8 {
                if crc & 1 != 0 {
                    crc = (crc >> 1) ^ 0xedb88320
                } else {
                    crc >>= 1
                }
            }
        }
        return crc ^ 0xffffffff
    }
}
