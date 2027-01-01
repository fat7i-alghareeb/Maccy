import Defaults
import SwiftUI

struct FooterItemView: View {
  @Default(.toolbarFooter) private var toolbar
  @Default(.windowSize) private var windowSize
  @Bindable var item: FooterItem
  @Environment(AppState.self) private var appState

  private var symbol: String {
    switch item.title {
    case "clear", "clear_all": "trash"
    case "preferences": "gearshape"
    case "about": "info.circle"
    default: "xmark.circle"
    }
  }

  private var tint: Color {
    if item.isSelected { return .white }
    switch item.title {
    case "clear", "clear_all": return Color(red: 1, green: 0.604, blue: 0.573)
    case "preferences": return Color(red: 0.53, green: 0.776, blue: 1)
    default: return .white
    }
  }

  var body: some View {
    ConfirmationView(item: item) {
      ListItemView(
        id: item.id,
        selectionId: item.id,
        shortcuts: toolbar ? [] : item.shortcuts,
        isSelected: item.isSelected,
        accessibilityLabel: NSLocalizedString(item.title, comment: "")
      ) {
        if toolbar {
          let layout = windowSize.width < 440
            ? AnyLayout(VStackLayout(spacing: 2))
            : AnyLayout(HStackLayout(spacing: 6))
          layout {
            Image(systemName: symbol)
            Text(verbatim: NSLocalizedString(item.title, comment: "")
              .trimmingCharacters(in: CharacterSet(charactersIn: ".…")))
          }
          .font(.system(size: 13, weight: .medium))
          .foregroundStyle(tint)
        } else {
          Text(LocalizedStringKey(item.title))
            .minimumScaleFactor(0.8)
        }
      }
    }
    .fixedSize(horizontal: toolbar, vertical: false)
    .help(LocalizedStringKey(item.title))
    .onHover { hovering in
      if hovering && appState.preview.state.isOpen {
        appState.preview.togglePreview()
      }
    }
  }
}
