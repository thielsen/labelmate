//
//  PDFRenderer.swift
//  MyApp
//
//  Created by Simon Green on 31/12/2026.
//


import AppKit
import CoreGraphics
import PDFKit
import UniformTypeIdentifiers

enum PDFRenderer {

    // A4 dimensions in PDF points (72 points per inch)
    private static let pageWidth: CGFloat = 595.276
    private static let pageHeight: CGFloat = 841.89

    // L7169 dimensions in millimetres
    private static let labelWidth: CGFloat = 99.1
    private static let labelHeight: CGFloat = 139.0

    private static let leftMargin: CGFloat = 4.63
    private static let topMargin: CGFloat = 9.5
    private static let horizontalPitch: CGFloat = 101.64

    // Convert millimetres into PDF points
    private static func points(_ mm: CGFloat) -> CGFloat {
        mm * 72.0 / 25.4
    }

    @MainActor
    static func render(labels: [LabelItem], to url: URL) throws {


        var mediaBox = CGRect(
            x: 0,
            y: 0,
            width: pageWidth,
            height: pageHeight
        )

        guard let context = CGContext(
            url as CFURL,
            mediaBox: &mediaBox,
            nil
        ) else {
            throw NSError(
                domain: "LabelMate",
                code: 1,
                userInfo: [
                    NSLocalizedDescriptionKey:
                        "Could not create the PDF document."
                ]
            )
        }

        context.beginPDFPage(nil)

        for label in labels {

            guard label.isOccupied else {
                continue
            }

            let column = label.id % 2
            let row = label.id / 2

            let x = points(
                leftMargin + CGFloat(column) * horizontalPitch
            )

            // PDF coordinates start at the bottom of the page.
            let y = pageHeight - points(
                topMargin +
                CGFloat(row) * labelHeight +
                labelHeight
            )

            let targetRect = CGRect(
                x: x,
                y: y,
                width: points(labelWidth),
                height: points(labelHeight)
            )

            context.saveGState()

            if let pdfData = label.pdfData {
                drawPDF(pdfData, in: targetRect, context: context)
            } else if let image = label.image {
                drawImage(image, in: targetRect, context: context)
            }

            context.restoreGState()
        }

        context.endPDFPage()
        context.closePDF()
    }

    private static func drawPDF(
        _ data: Data,
        in rect: CGRect,
        context: CGContext
    ) {

        guard
            let provider = CGDataProvider(data: data as CFData),
            let document = CGPDFDocument(provider),
            let page = document.page(at: 1)
        else {
            return
        }

        let transform = page.getDrawingTransform(
            .mediaBox,
            rect: rect,
            rotate: 0,
            preserveAspectRatio: true
        )

        context.saveGState()
        context.concatenate(transform)
        context.drawPDFPage(page)
        context.restoreGState()
    }

    private static func drawImage(
        _ image: NSImage,
        in rect: CGRect,
        context: CGContext
    ) {

        var proposedRect = CGRect(origin: .zero, size: image.size)

        guard let cgImage = image.cgImage(
            forProposedRect: &proposedRect,
            context: nil,
            hints: nil
        ) else {
            return
        }

        let imageRatio = CGFloat(cgImage.width) /
                         CGFloat(cgImage.height)

        let targetRatio = rect.width / rect.height

        let drawRect: CGRect

        if imageRatio > targetRatio {

            let height = rect.width / imageRatio

            drawRect = CGRect(
                x: rect.minX,
                y: rect.midY - height / 2,
                width: rect.width,
                height: height
            )

        } else {

            let width = rect.height * imageRatio

            drawRect = CGRect(
                x: rect.midX - width / 2,
                y: rect.minY,
                width: width,
                height: rect.height
            )
        }

        context.draw(cgImage, in: drawRect)
    }
    @MainActor
    static func export(labels: [LabelItem]) throws {

        let panel = NSSavePanel()
        panel.title = "Export LabelMate PDF"
        panel.nameFieldStringValue = "LabelMate.pdf"
        panel.allowedContentTypes = [.pdf]

        guard panel.runModal() == .OK,
              let url = panel.url else {
            return
        }

        try render(labels: labels, to: url)
    }
}

