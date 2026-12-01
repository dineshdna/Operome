import Foundation
import UIKit

struct StoredCaseAttachment: Identifiable, Hashable, Sendable {
    var id: String { url.lastPathComponent }
    let url: URL
    let createdAt: Date
}

enum AttachmentStorageService {
    private static let rootFolderName = "OperomeAttachments"
    private static let thumbnailCache = NSCache<NSString, UIImage>()

    static func attachments(for caseID: UUID) -> [StoredCaseAttachment] {
        let dir = directory(for: caseID)
        guard let urls = try? FileManager.default.contentsOfDirectory(
            at: dir,
            includingPropertiesForKeys: [.creationDateKey],
            options: [.skipsHiddenFiles]
        ) else {
            return []
        }

        return urls
            .filter {
                let ext = $0.pathExtension.lowercased()
                let name = $0.lastPathComponent
                return ["jpg", "jpeg", "png"].contains(ext) && !name.hasPrefix("thumb_")
            }
            .map { url in
                let values = try? url.resourceValues(forKeys: [.creationDateKey])
                return StoredCaseAttachment(url: url, createdAt: values?.creationDate ?? .distantPast)
            }
            .sorted { $0.createdAt > $1.createdAt }
    }

    static func primaryThumbnail(for caseID: UUID) -> UIImage? {
        if let cached = thumbnailCache.object(forKey: caseID.uuidString as NSString) {
            return cached
        }
        guard let first = attachments(for: caseID).first else { return nil }
        let thumbURL = first.url.deletingLastPathComponent().appendingPathComponent("thumb_\(first.url.lastPathComponent)")
        if let thumb = UIImage(contentsOfFile: thumbURL.path) {
            thumbnailCache.setObject(thumb, forKey: caseID.uuidString as NSString)
            return thumb
        }
        if let full = UIImage(contentsOfFile: first.url.path) {
            let generated = resizedThumbnail(from: full, maxDimension: 200)
            if let jpeg = generated.jpegData(compressionQuality: 0.72) {
                try? jpeg.write(to: thumbURL, options: [.atomic, .completeFileProtection])
            }
            thumbnailCache.setObject(generated, forKey: caseID.uuidString as NSString)
            return generated
        }
        return nil
    }

    @discardableResult
    static func saveImageData(_ data: Data, for caseID: UUID) throws -> StoredCaseAttachment {
        let dir = directory(for: caseID)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)

        let filename = "\(UUID().uuidString).jpg"
        let fileURL = dir.appendingPathComponent(filename)
        let thumbURL = dir.appendingPathComponent("thumb_\(filename)")

        if let image = UIImage(data: data) {
            let compressed = image.jpegData(compressionQuality: 0.78) ?? data
            try compressed.write(to: fileURL, options: [.atomic, .completeFileProtection])

            let thumb = resizedThumbnail(from: image, maxDimension: 200)
            if let thumbData = thumb.jpegData(compressionQuality: 0.72) {
                try? thumbData.write(to: thumbURL, options: [.atomic, .completeFileProtection])
            }
            thumbnailCache.setObject(thumb, forKey: caseID.uuidString as NSString)
        } else {
            try data.write(to: fileURL, options: [.atomic, .completeFileProtection])
        }

        return StoredCaseAttachment(url: fileURL, createdAt: .now)
    }

    static func delete(_ attachment: StoredCaseAttachment) {
        let caseID = attachment.url.deletingLastPathComponent().lastPathComponent
        thumbnailCache.removeObject(forKey: caseID as NSString)
        let thumbURL = attachment.url.deletingLastPathComponent().appendingPathComponent("thumb_\(attachment.url.lastPathComponent)")
        try? FileManager.default.removeItem(at: thumbURL)
        try? FileManager.default.removeItem(at: attachment.url)
    }

    static func deleteAll(for caseID: UUID) {
        thumbnailCache.removeObject(forKey: caseID.uuidString as NSString)
        try? FileManager.default.removeItem(at: directory(for: caseID))
    }

    static func deleteAllAttachments() {
        thumbnailCache.removeAllObjects()
        let root = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent(rootFolderName, isDirectory: true)
        try? FileManager.default.removeItem(at: root)
    }

    private static func resizedThumbnail(from image: UIImage, maxDimension: CGFloat) -> UIImage {
        let size = image.size
        guard size.width > maxDimension || size.height > maxDimension else { return image }
        let ratio = min(maxDimension / size.width, maxDimension / size.height)
        let targetSize = CGSize(width: size.width * ratio, height: size.height * ratio)
        let renderer = UIGraphicsImageRenderer(size: targetSize)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: targetSize))
        }
    }

    private static func directory(for caseID: UUID) -> URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent(rootFolderName, isDirectory: true)
            .appendingPathComponent(caseID.uuidString, isDirectory: true)
    }
}
