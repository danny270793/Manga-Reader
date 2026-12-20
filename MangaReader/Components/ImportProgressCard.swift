import SwiftUI

/// A card shown while an import waits for iCloud to download its files.
/// It says how many files are ready, and can be cancelled.
struct ImportProgressCard: View {
  @Environment(LibraryModel.self) private var library

  var body: some View {
    if let busy = library.busy {
      HStack(spacing: 12) {
        ProgressView()
        VStack(alignment: .leading, spacing: 2) {
          Text(busy.total > 0 ? L("icloudWaiting", busy.done, busy.total) : L("importPreparing"))
            .font(.subheadline.weight(.medium))
          Text(L("icloudWaitingHint"))
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        Spacer(minLength: 8)
        Button(L("cancel"), role: .cancel) {
          library.cancelImport()
        }
        .buttonStyle(.glass)
      }
      .padding(14)
      .glassEffect(.regular, in: .rect(cornerRadius: 20))
      .padding(.horizontal)
      .padding(.bottom, 12)
    }
  }
}

extension View {
  /// Shows the import progress card at the bottom of the screen while an import waits.
  func importProgressOverlay() -> some View {
    overlay(alignment: .bottom) {
      ImportProgressCard()
    }
  }
}
