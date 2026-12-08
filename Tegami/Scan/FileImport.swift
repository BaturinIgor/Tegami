import PDFKit
import UIKit
import UniformTypeIdentifiers

/// Letters that arrive as files (a PDF from a city office website, an email attachment, a scan from a printer).
enum FileImport {
    static let types: [UTType] = [.pdf, .image]
    static let maxPages = 4

    /// Pages of all chosen files in order, at most `maxPages`. PDFs are rendered at about 1800 px on the long side.
    static func pages(from urls: [URL]) -> [UIImage] {
        var pages: [UIImage] = []
        for url in urls where pages.count < maxPages {
            let scoped = url.startAccessingSecurityScopedResource()
            defer { if scoped { url.stopAccessingSecurityScopedResource() } }
            if UTType(filenameExtension: url.pathExtension)?.conforms(to: .pdf) == true, let doc = PDFDocument(url: url) {
                for index in 0..<doc.pageCount where pages.count < maxPages {
                    if let page = doc.page(at: index) { pages.append(render(page)) }
                }
            } else if let data = try? Data(contentsOf: url), let image = UIImage(data: data) {
                pages.append(image)
            }
        }
        return pages
    }

    static func render(_ page: PDFPage, longSide: CGFloat = 1800) -> UIImage {
        let bounds = page.bounds(for: .mediaBox)
        let scale = longSide / max(bounds.width, bounds.height, 1)
        let size = CGSize(width: (bounds.width * scale).rounded(), height: (bounds.height * scale).rounded())
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: size, format: format).image { ctx in
            UIColor.white.setFill()
            ctx.fill(CGRect(origin: .zero, size: size))
            ctx.cgContext.translateBy(x: 0, y: size.height)
            ctx.cgContext.scaleBy(x: scale, y: -scale)
            page.draw(with: .mediaBox, to: ctx.cgContext)
        }
    }
}
