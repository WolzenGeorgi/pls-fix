import SwiftUI

struct DiffOverlayView: View {
    let referenceImage: CGImage
    let currentImage: CGImage
    @State private var sliderPosition: CGFloat = 0.5

    var body: some View {
        GeometryReader { geo in
            let dividerX: CGFloat = geo.size.width * sliderPosition

            ZStack {
                // After (bottom layer, full)
                Image(decorative: currentImage, scale: 1.0)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                // Before (top layer, masked to left of slider)
                Image(decorative: referenceImage, scale: 1.0)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .mask(alignment: .leading) {
                        Rectangle()
                            .frame(width: dividerX)
                    }

                // Divider line
                Rectangle()
                    .fill(.white)
                    .frame(width: 2, height: geo.size.height)
                    .position(x: dividerX, y: geo.size.height / 2)
                    .shadow(color: .black.opacity(0.3), radius: 2)

                // Handle
                Circle()
                    .fill(.white)
                    .frame(width: 24, height: 24)
                    .shadow(color: .black.opacity(0.3), radius: 3)
                    .overlay {
                        Image(systemName: "arrow.left.and.right")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(.secondary)
                    }
                    .position(x: dividerX, y: geo.size.height / 2)

                // Labels
                HStack {
                    Text("Before")
                        .font(.caption2.bold())
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(.ultraThinMaterial)
                        .clipShape(RoundedRectangle(cornerRadius: 4))
                        .padding(8)
                    Spacer()
                    Text("After")
                        .font(.caption2.bold())
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(.ultraThinMaterial)
                        .clipShape(RoundedRectangle(cornerRadius: 4))
                        .padding(8)
                }
                .frame(maxHeight: .infinity, alignment: .top)
            }
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        sliderPosition = max(0, min(1, value.location.x / geo.size.width))
                    }
            )
        }
    }
}
