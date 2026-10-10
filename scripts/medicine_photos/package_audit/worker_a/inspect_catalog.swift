import Foundation
import PDFKit
import AppKit
let root = URL(fileURLWithPath: CommandLine.arguments[1])
guard let doc = PDFDocument(url: root.appendingPathComponent("hlb_product_catalog.pdf")) else { fatalError("Invalid PDF") }
print("pages", doc.pageCount)
for i in 0..<doc.pageCount { if let page = doc.page(at: i) { print("PAGE", i+1, page.string ?? "") } }
for i in 0..<doc.pageCount {
 let image = doc.page(at:i)!.thumbnail(of: NSSize(width:1400,height:1800), for: .mediaBox)
 let bitmap = NSBitmapImageRep(data: image.tiffRepresentation!)!
 try bitmap.representation(using:.png,properties:[:])!.write(to:root.appendingPathComponent("hlb-page-\(i+1).png"))
}
