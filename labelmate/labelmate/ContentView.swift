
import SwiftUI
import AppKit
import PDFKit
import UniformTypeIdentifiers

struct ContentView: View {

    private let pageWidth: CGFloat = 210
    private let pageHeight: CGFloat = 297

    private let labelWidth: CGFloat = 99.1
    private let labelHeight: CGFloat = 139

    private let leftMargin: CGFloat = 4.63
    private let topMargin: CGFloat = 9.5
    private let horizontalPitch: CGFloat = 101.64

    @State private var labels = (0..<4).map {
        LabelItem(id: $0)
    }

    var body: some View {
        GeometryReader { geometry in

            let scale = min(
                (geometry.size.width - 60) / pageWidth,
                (geometry.size.height - 180) / pageHeight
            )

            let sheetWidth = pageWidth * scale
            let sheetHeight = pageHeight * scale

            VStack(spacing: 16) {

                header

                Spacer(minLength: 0)

                ZStack(alignment: .topLeading) {

                    Rectangle()
                        .fill(.white)
                        .shadow(
                            color: .black.opacity(0.18),
                            radius: 8,
                            y: 3
                        )

                    ForEach(labels.indices, id: \.self) { index in

                        let column = index % 2
                        let row = index / 2

                        LabelSlotView(
                            label: labels[index],
                            scale: scale,
                            width: labelWidth,
                            height: labelHeight,
                            onImageLoaded: { image, fileName, pdfData in
                                labels[index].image = image
                                labels[index].fileName = fileName
                                labels[index].pdfData = pdfData
                            },
                            onClear: {
                                labels[index].clear()
                            }
                        )
                        .frame(
                            width: labelWidth * scale,
                            height: labelHeight * scale
                        )
                        .offset(
                            x: (leftMargin + CGFloat(column) * horizontalPitch) * scale,
                            y: (topMargin + CGFloat(row) * labelHeight) * scale
                        )
                    }
                }
                .frame(width: sheetWidth, height: sheetHeight)

                Spacer(minLength: 0)

                footer
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(24)
        }
        .frame(minWidth: 420, minHeight: 480)
    }

    private var header: some View {
        VStack(spacing: 4) {
            Text("LabelMate")
                .font(.title2.bold())

            Text("AVERY L7169 · A4 · 4 LABELS")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    
    
    private var footer: some View {
        HStack {
            Text("\(labels.filter(\.isOccupied).count) of 4 labels loaded")
                .font(.caption)
                .foregroundStyle(.secondary)

            Spacer()

            Button("Clear sheet", systemImage: "trash") {
                for index in labels.indices {
                    labels[index].clear()
                }
            }
            .disabled(labels.allSatisfy { !$0.isOccupied })

            Button("Export PDF", systemImage: "square.and.arrow.up") {
                do {
                    try PDFRenderer.export(labels: labels)
                } catch {
                    print("PDF export failed: \(error.localizedDescription)")
                }
            }
            .disabled(labels.allSatisfy { !$0.isOccupied })

            Button("Print", systemImage: "printer") {
                do {
                    try PrintService.print(labels: labels)
                } catch {
                    print("Printing failed: \(error.localizedDescription)")
                }
            }
            .disabled(labels.allSatisfy { !$0.isOccupied })
        }
    }
}

struct LabelSlotView: View {

    let label: LabelItem
    let scale: CGFloat
    let width: CGFloat
    let height: CGFloat
    let onImageLoaded: (NSImage, String, Data?) -> Void
    let onClear: () -> Void

    @State private var isTargeted = false

    var body: some View {

        ZStack {

            RoundedRectangle(cornerRadius: 3)
                .fill(
                    isTargeted
                    ? Color.blue.opacity(0.12)
                    : Color.gray.opacity(0.035)
                )

            if let image = label.image {

                Image(nsImage: image)
                    .resizable()
                    .scaledToFit()
                    .padding(3 * scale)

            } else {

                VStack(spacing: 8) {
                    Image(systemName: "plus.circle")
                        .font(.system(size: 22 * scale))

                    Text("DROP LABEL")
                        .font(.system(size: 8 * scale, weight: .medium))
                }
                .foregroundStyle(.secondary)
            }

            RoundedRectangle(cornerRadius: 3)
                .stroke(
                    isTargeted ? Color.blue : Color.gray.opacity(0.55),
                    lineWidth: isTargeted ? 2 : 0.7
                )
        }
        .overlay(alignment: .topTrailing) {
            if label.isOccupied {
                controls
            }
        }
        .contentShape(Rectangle())
        .onDrop(
            of: [UTType.fileURL],
            isTargeted: $isTargeted
        ) { providers in

            guard let provider = providers.first else {
                return false
            }

            provider.loadObject(ofClass: NSURL.self) { object, error in

                guard let fileURL = object as? NSURL else {
                    return
                }

                let url = fileURL as URL
                guard let loaded = LabelFileLoader.load(from: url) else {
                    return
                }

                DispatchQueue.main.async {
                    onImageLoaded(
                        loaded.image,
                        loaded.fileName,
                        loaded.pdfData
                    )
                }
            }

            return true
        }
    }


    private var controls: some View {
        Button(action: onClear) {
            Image(systemName: "trash")
                .foregroundStyle(.red)
                .font(.system(size: 13, weight: .semibold))
                .padding(7)
                .background(.regularMaterial)
                .clipShape(RoundedRectangle(cornerRadius: 6))
        }
        .buttonStyle(.borderless)
        .help("Remove label")
        .padding(5)
    }

}


struct LoadedLabel {
    let image: NSImage
    let fileName: String
    let pdfData: Data?
}

enum LabelFileLoader {

    static func load(from url: URL) -> LoadedLabel? {

        let hasAccess = url.startAccessingSecurityScopedResource()
        defer {
            if hasAccess {
                url.stopAccessingSecurityScopedResource()
            }
        }

        let ext = url.pathExtension.lowercased()

        if ext == "pdf" {

            guard
                let data = try? Data(contentsOf: url),
                let document = PDFDocument(data: data),
                let page = document.page(at: 0)
            else {
                return nil
            }

            let image = page.thumbnail(
                of: CGSize(width: 2400, height: 3360),
                for: .mediaBox
            )

            return LoadedLabel(
                image: image,
                fileName: url.lastPathComponent,
                pdfData: data
            )
        }

        if ["png", "jpg", "jpeg"].contains(ext),
           let image = NSImage(contentsOf: url) {

            return LoadedLabel(
                image: image,
                fileName: url.lastPathComponent,
                pdfData: nil
            )
        }

        return nil
    }
}


#Preview {
    ContentView()
}
