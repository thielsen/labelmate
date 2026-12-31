
import SwiftUI

struct ContentView: View {

    // Avery L7169 dimensions, in millimetres
    private let pageWidth: CGFloat = 210
    private let pageHeight: CGFloat = 297

    private let labelWidth: CGFloat = 99.1
    private let labelHeight: CGFloat = 139

    private let leftMargin: CGFloat = 4.63
    private let topMargin: CGFloat = 9.5
    private let horizontalPitch: CGFloat = 101.64

    var body: some View {
        GeometryReader { geometry in

            let scale = min(
                (geometry.size.width - 60) / pageWidth,
                (geometry.size.height - 60) / pageHeight
            )

            let sheetWidth = pageWidth * scale
            let sheetHeight = pageHeight * scale

            VStack(spacing: 16) {

                VStack(spacing: 4) {
                    Text("LabelMate")
                        .font(.title2.bold())

                    Text("AVERY L7169  ·  A4  ·  4 LABELS")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 0)

                // A4 sheet preview
                ZStack(alignment: .topLeading) {

                    Rectangle()
                        .fill(.white)
                        .shadow(
                            color: .black.opacity(0.18),
                            radius: 8,
                            y: 3
                        )

                    ForEach(0..<4, id: \.self) { index in

                        let column = index % 2
                        let row = index / 2

                        RoundedRectangle(cornerRadius: 3 * scale)
                            .fill(Color.gray.opacity(0.035))
                            .overlay {
                                RoundedRectangle(cornerRadius: 3 * scale)
                                    .stroke(
                                        Color.gray.opacity(0.55),
                                        lineWidth: 0.7
                                    )
                            }
                            .overlay {
                                Text("LABEL \(index + 1)")
                                    .font(
                                        .system(
                                            size: max(8, 3.5 * scale),
                                            weight: .medium
                                        )
                                    )
                                    .foregroundStyle(.gray.opacity(0.6))
                            }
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

                Text("Drag shipping labels onto a position to get started")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(24)
        }
        .frame(minWidth: 550, minHeight: 650)
    }
}

#Preview {
    ContentView()
}
