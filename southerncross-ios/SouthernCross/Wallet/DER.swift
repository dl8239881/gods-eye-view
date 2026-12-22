import Foundation

enum DER {
    static func sequence(_ parts: [Data]) -> Data { tagged(0x30, concat(parts)) }
    static func set(_ parts: [Data]) -> Data { tagged(0x31, concat(parts.sorted { $0.lexicographicallyPrecedes($1) })) }
    static func octetString(_ data: Data) -> Data { tagged(0x04, data) }
    static func null() -> Data { Data([0x05, 0x00]) }
    static func oid(_ dotted: String) -> Data {
        let parts = dotted.split(separator: ".").compactMap { Int($0) }
        guard parts.count >= 2 else { return Data() }
        var body = Data([UInt8(parts[0] * 40 + parts[1])])
        for value in parts.dropFirst(2) {
            body.append(contentsOf: base128(value))
        }
        return tagged(0x06, body)
    }

    static func integer(_ data: Data) -> Data {
        var bytes = Array(data)
        while bytes.count > 1 && bytes[0] == 0 && (bytes[1] & 0x80) == 0 {
            bytes.removeFirst()
        }
        if let first = bytes.first, first & 0x80 != 0 {
            bytes.insert(0, at: 0)
        }
        if bytes.isEmpty { bytes = [0] }
        return tagged(0x02, Data(bytes))
    }

    static func integer(_ value: Int) -> Data {
        var v = value
        var bytes: [UInt8] = []
        repeat {
            bytes.insert(UInt8(v & 0xff), at: 0)
            v >>= 8
        } while v > 0
        return integer(Data(bytes))
    }

    static func utf8Time(_ date: Date) -> Data {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(secondsFromGMT: 0)
        f.dateFormat = "yyMMddHHmmss'Z'"
        return tagged(0x17, Data(f.string(from: date).utf8))
    }

    static func explicit(_ tag: UInt8, _ content: Data) -> Data {
        tagged(0xa0 | tag, content)
    }

    static func implicit(_ tag: UInt8, _ content: Data) -> Data {
        tagged(0xa0 | tag, content)
    }

    static func tagged(_ tag: UInt8, _ content: Data) -> Data {
        var out = Data([tag])
        out.append(length(content.count))
        out.append(content)
        return out
    }

    static func concat(_ parts: [Data]) -> Data {
        parts.reduce(into: Data()) { $0.append($1) }
    }

    static func length(_ count: Int) -> Data {
        if count < 128 { return Data([UInt8(count)]) }
        var value = count
        var bytes: [UInt8] = []
        while value > 0 {
            bytes.insert(UInt8(value & 0xff), at: 0)
            value >>= 8
        }
        return Data([0x80 | UInt8(bytes.count)] + bytes)
    }

    static func base128(_ value: Int) -> [UInt8] {
        var v = value
        var bytes: [UInt8] = [UInt8(v & 0x7f)]
        v >>= 7
        while v > 0 {
            bytes.insert(UInt8(0x80 | (v & 0x7f)), at: 0)
            v >>= 7
        }
        return bytes
    }

    static func parseTLV(_ data: Data, offset: inout Int) -> (tag: UInt8, value: Data)? {
        guard offset < data.count else { return nil }
        let tag = data[offset]
        offset += 1
        guard offset < data.count else { return nil }
        var len = Int(data[offset])
        offset += 1
        if len & 0x80 != 0 {
            let count = len & 0x7f
            guard count > 0, offset + count <= data.count else { return nil }
            len = 0
            for _ in 0..<count {
                len = (len << 8) | Int(data[offset])
                offset += 1
            }
        }
        guard offset + len <= data.count else { return nil }
        let value = data.subdata(in: offset..<(offset + len))
        offset += len
        return (tag, value)
    }
}

enum X509 {
    static func issuerAndSerial(from certificate: Data) -> (issuer: Data, serial: Data)? {
        var offset = 0
        guard let cert = DER.parseTLV(certificate, offset: &offset), cert.tag == 0x30 else { return nil }
        var tbsOffset = 0
        guard let tbs = DER.parseTLV(cert.value, offset: &tbsOffset), tbs.tag == 0x30 else { return nil }
        var inner = 0
        // Optional version [0]
        if inner < tbs.value.count, tbs.value[inner] == 0xa0 {
            _ = DER.parseTLV(tbs.value, offset: &inner)
        }
        guard let serialTLV = DER.parseTLV(tbs.value, offset: &inner), serialTLV.tag == 0x02 else { return nil }
        _ = DER.parseTLV(tbs.value, offset: &inner) // signature alg
        let issuerStart = inner
        guard DER.parseTLV(tbs.value, offset: &inner) != nil else { return nil }
        let issuer = tbs.value.subdata(in: issuerStart..<inner)
        return (issuer, serialTLV.value)
    }
}
