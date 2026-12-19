import SwiftUI

/// One page of a volume. Pinch to zoom, double tap to go back to fit.
struct PageView: View {
  let model: ReaderModel
  let index: Int
  @State private var image: UIImage?
  @State private var loaded = false
  @State private var zoom: CGFloat = 1

  var body: some View {
    Group {
      if let image {
        Image(uiImage: image)
          .resizable()
          .scaledToFit()
          .scaleEffect(zoom)
          .gesture(
            MagnifyGesture()
              .onChanged { zoom = min(max($0.magnification, 1), 4) }
              .onEnded { _ in if zoom < 1.05 { zoom = 1 } }
          )
          .onTapGesture(count: 2) { withAnimation(.smooth) { zoom = 1 } }
      } else if loaded {
        ContentUnavailableView(L("readerPageMissing"), systemImage: "photo")
          .foregroundStyle(.white)
      } else {
        ProgressView()
          .tint(.white)
      }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .task {
      image = await model.pageImage(at: index)
      loaded = true
    }
  }
}
