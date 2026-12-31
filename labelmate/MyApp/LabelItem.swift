//
//  LabelItem.swift
//  MyApp
//
//  Created by Simon Green on 31/12/2026.
//

import AppKit

struct LabelItem: Identifiable {
    let id: Int
    var image: NSImage? = nil
    var fileName: String? = nil
    var pdfData: Data? = nil

    var isOccupied: Bool {
        image != nil
    }

    mutating func clear() {
        image = nil
        fileName = nil
        pdfData = nil
    }
}
