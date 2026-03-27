import SwiftUI

struct AnnotationTemplate: Identifiable, Sendable {
    let id: String
    let label: String
    let icon: String
    let comment: String
    let toolType: AnnotationTool
}

let defaultTemplates: [AnnotationTemplate] = [
    AnnotationTemplate(id: "spacing", label: "Spacing", icon: "arrow.up.and.down", comment: "Zu viel Spacing", toolType: .pin),
    AnnotationTemplate(id: "color", label: "Farbe", icon: "paintpalette", comment: "Farbe ändern", toolType: .pin),
    AnnotationTemplate(id: "remove", label: "Entfernen", icon: "trash", comment: "Element entfernen", toolType: .rect),
    AnnotationTemplate(id: "bigger", label: "Größer", icon: "arrow.up.left.and.arrow.down.right", comment: "Element vergrößern", toolType: .rect),
    AnnotationTemplate(id: "smaller", label: "Kleiner", icon: "arrow.down.right.and.arrow.up.left", comment: "Element verkleinern", toolType: .rect),
    AnnotationTemplate(id: "align", label: "Ausrichten", icon: "align.horizontal.center", comment: "Ausrichtung korrigieren", toolType: .pin),
    AnnotationTemplate(id: "font", label: "Schrift", icon: "textformat", comment: "Schriftgröße/Schriftart anpassen", toolType: .pin),
    AnnotationTemplate(id: "border", label: "Rahmen", icon: "square", comment: "Rahmen/Ecken anpassen", toolType: .rect),
]

struct AnnotationTemplatesView: View {
    var onTemplate: (AnnotationTemplate) -> Void

    private let columns: [GridItem] = [
        GridItem(.flexible()),
        GridItem(.flexible()),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Templates")
                .font(.headline)
                .padding(.horizontal, 4)

            LazyVGrid(columns: columns, spacing: 6) {
                ForEach(defaultTemplates) { template in
                    Button {
                        onTemplate(template)
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: template.icon)
                                .font(.system(size: 12))
                                .frame(width: 16)
                            Text(template.label)
                                .font(.caption)
                            Spacer()
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 6)
                        .background(DesignTokens.backgroundSecondary)
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                    }
                    .buttonStyle(.plain)
                    .help(template.comment)
                }
            }
        }
        .padding(12)
        .frame(width: 240)
    }
}
