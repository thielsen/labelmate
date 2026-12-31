//
//  PrintService.swift
//  labelmate
//
//  Created by Simon Green on 31/12/2026.
//


import AppKit
import PDFKit

enum PrintService {

    @MainActor
    static func print(labels: [LabelItem]) throws {

        // Generate a temporary A4 PDF
        let temporaryURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("pdf")

        defer {
            try? FileManager.default.removeItem(at: temporaryURL)
        }

        try PDFRenderer.render(labels: labels, to: temporaryURL)

        // Load the generated PDF
        guard let document = PDFDocument(url: temporaryURL) else {
            throw NSError(
                domain: "LabelMate",
                code: 2,
                userInfo: [
                    NSLocalizedDescriptionKey:
                        "Could not load the print document."
                ]
            )
        }

        // Configure A4 paper
        let printInfo = NSPrintInfo.shared.copy() as! NSPrintInfo

        printInfo.paperSize = NSSize(
            width: 595.276,
            height: 841.89
        )

        printInfo.orientation = .portrait

        // Remove software margins to preserve PDF coordinates
        printInfo.topMargin = 0
        printInfo.bottomMargin = 0
        printInfo.leftMargin = 0
        printInfo.rightMargin = 0

        // Create a print operation directly from the PDF
        guard let operation = document.printOperation(
            for: printInfo,
            scalingMode: .pageScaleNone,
            autoRotate: false
        ) else {
            throw NSError(
                domain: "LabelMate",
                code: 3,
                userInfo: [
                    NSLocalizedDescriptionKey:
                        "Could not create the print operation."
                ]
            )
        }

        operation.showsPrintPanel = true
        operation.showsProgressPanel = true

        operation.run()
    }
}
