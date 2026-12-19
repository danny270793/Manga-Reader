import MangaCore
import SwiftUI

/// Reads one volume page by page on a black background.
/// A tap shows or hides the bars. Swipe left or right to turn the page.
struct ReaderView: View {
  @Environment(LibraryModel.self) private var library
  let mangaID: UUID
  let volumeID: UUID
  @State private var reader: ReaderModel?
  @State private var showChrome = true

  var body: some View {
    Group {
      if let reader, reader.pageCount > 0 {
        ReadingPages(reader: reader, showChrome: $showChrome)
      } else if reader?.failed == true || library.store == nil {
        ContentUnavailableView(L("readerCannotOpen"), systemImage: "exclamationmark.triangle")
          .foregroundStyle(.white)
      } else {
        ProgressView()
          .tint(.white)
      }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(.black)
    .navigationBarTitleDisplayMode(.inline)
    .toolbar(showChrome ? .visible : .hidden, for: .navigationBar)
    .statusBarHidden(!showChrome)
    .toolbarBackground(.hidden, for: .navigationBar)
    // Reading takes the whole screen: the Library and Settings tab bar stays away.
    .toolbar(.hidden, for: .tabBar)
    .onDisappear {
      // Save the last page turn, then let the library show the new progress.
      let model = reader
      Task {
        await model?.flush()
        await library.refresh()
      }
    }
    .task {
      guard reader == nil, let store = library.store, let volume = library.manga(id: mangaID)?.volume(id: volumeID) else {
        return
      }
      let model = ReaderModel(store: store, mangaID: mangaID, volume: volume)
      reader = model
      await model.open()
    }
  }
}

/// The page pager and the page counter. Kept apart so it can watch the reader.
private struct ReadingPages: View {
  let reader: ReaderModel
  @Binding var showChrome: Bool

  var body: some View {
    TabView(selection: Binding(get: { reader.currentPage }, set: { reader.show(page: $0) })) {
      ForEach(0..<reader.pageCount, id: \.self) { index in
        PageView(model: reader, index: index)
          .tag(index)
      }
    }
    .tabViewStyle(.page(indexDisplayMode: .never))
    .contentShape(.rect)
    .onTapGesture { showChrome.toggle() }
    .overlay(alignment: .bottom) {
      if showChrome {
        Text("\(reader.currentPage + 1) / \(reader.pageCount)")
          .font(.footnote.monospacedDigit())
          .foregroundStyle(.white)
          .padding(.horizontal, 12)
          .padding(.vertical, 6)
          .glassEffect(.regular, in: .capsule)
          .padding(.bottom, 24)
      }
    }
  }
}
