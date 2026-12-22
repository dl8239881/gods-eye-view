import CryptoKit
import Foundation
import Security

enum PKCS7Error: LocalizedError {
    case importFailed
    case identityMissing
    case keyMissing
    case signFailed
    case certificateMissing

    var errorDescription: String? {
        switch self {
        case .importFailed: return "The .p12 file or password could not be opened."
        case .identityMissing: return "The .p12 file does not contain a signing identity."
        case .keyMissing: return "The Pass Type ID private key is missing."
        case .signFailed: return "The pass signature could not be created."
        case .certificateMissing: return "The Pass Type ID certificate is missing."
        }
    }
}

enum PKCS7Signer {
    static func importIdentity(p12: Data, password: String) throws -> (SecIdentity, SecCertificate, Data) {
        let options = [kSecImportExportPassphrase as String: password] as CFDictionary
        var items: CFArray?
        let status = SecPKCS12Import(p12 as CFData, options, &items)
        guard status == errSecSuccess, let array = items as? [[String: Any]], let first = array.first else {
            throw PKCS7Error.importFailed
        }
        guard let identityRef = first[kSecImportItemIdentity as String] else {
            throw PKCS7Error.identityMissing
        }
        let secIdentity = identityRef as! SecIdentity
        var certificate: SecCertificate?
        SecIdentityCopyCertificate(secIdentity, &certificate)
        guard let certificate else { throw PKCS7Error.certificateMissing }
        let certData = SecCertificateCopyData(certificate) as Data
        return (secIdentity, certificate, certData)
    }

    static func sign(manifest: Data, identity: SecIdentity, certificateDER: Data, wwdrDER: Data) throws -> Data {
        var key: SecKey?
        SecIdentityCopyPrivateKey(identity, &key)
        guard let key else { throw PKCS7Error.keyMissing }

        let digest = Data(SHA256.hash(data: manifest))
        let signedAttrs = signedAttributes(digest: digest)
        // Sign the SET OF attributes (tag 0x31), not the implicit [0] wrapper.
        var error: Unmanaged<CFError>?
        guard let signature = SecKeyCreateSignature(key, .rsaSignatureMessagePKCS1v15SHA256, signedAttrs as CFData, &error) as Data? else {
            throw PKCS7Error.signFailed
        }

        guard let parsed = X509.issuerAndSerial(from: certificateDER) else { throw PKCS7Error.certificateMissing }

        let digestAlg = DER.sequence([DER.oid("2.16.840.1.101.3.4.2.1"), DER.null()])
        let signatureAlg = DER.sequence([DER.oid("1.2.840.113549.1.1.11"), DER.null()])
        let issuerSerial = DER.sequence([parsed.issuer, DER.integer(parsed.serial)])

        let signerInfo = DER.sequence([
            DER.integer(1),
            issuerSerial,
            digestAlg,
            DER.implicit(0, signedAttrsBody(digest: digest)),
            signatureAlg,
            DER.octetString(signature)
        ])

        let contentInfoInner = DER.sequence([DER.oid("1.2.840.113549.1.7.1")])
        let certificates = DER.implicit(0, certificateDER + wwdrDER)
        let signedData = DER.sequence([
            DER.integer(1),
            DER.set([digestAlg]),
            contentInfoInner,
            certificates,
            DER.set([signerInfo])
        ])
        return DER.sequence([
            DER.oid("1.2.840.113549.1.7.2"),
            DER.explicit(0, signedData)
        ])
    }

    private static func signedAttributes(digest: Data) -> Data {
        DER.set(attributeList(digest: digest))
    }

    private static func signedAttrsBody(digest: Data) -> Data {
        // Implicit [0] replaces the SET tag, so the body is the concatenated attributes.
        DER.concat(attributeList(digest: digest).sorted { $0.lexicographicallyPrecedes($1) })
    }

    private static func attributeList(digest: Data) -> [Data] {
        let contentType = DER.sequence([
            DER.oid("1.2.840.113549.1.9.3"),
            DER.set([DER.oid("1.2.840.113549.1.7.1")])
        ])
        let messageDigest = DER.sequence([
            DER.oid("1.2.840.113549.1.9.4"),
            DER.set([DER.octetString(digest)])
        ])
        let signingTime = DER.sequence([
            DER.oid("1.2.840.113549.1.9.5"),
            DER.set([DER.utf8Time(Date())])
        ])
        return [contentType, messageDigest, signingTime]
    }
}
