import Defaults
import SwiftUI

enum SelectionAppearance {
  case none
  case topConnection
  case bottomConnection
  case topBottomConnection

  func rect(cornerRadius: CGFloat) -> some Shape {
    var cornerRadii = RectangleCornerRadii()
    switch self {
    case .none:
      cornerRadii.topLeading = cornerRadius
      cornerRadii.topTrailing = cornerRadius
      cornerRadii.bottomLeading = cornerRadius
      cornerRadii.bottomTrailing = cornerRadius
    case .topConnection:
      cornerRadii.bottomLeading = cornerRadius
      cornerRadii.bottomTrailing = cornerRadius
    case .bottomConnection:
      cornerRadii.topLeading = cornerRadius
      cornerRadii.topTrailing = cornerRadius
    case .topBottomConnection:
      break
    }
    return .rect(cornerRadii: cornerRadii)
  }
}

struct ListItemView<Title: View, ID: Hashable>: View {
  var id: ID
  var selectionId: UUID
  var appIcon: ApplicationImage?
  var image: NSImage?
  var accessoryImage: NSImage?
  var attributedTitle: AttributedString?
  var shortcuts: [KeyShortcut]
  var isSelected: Bool
  var selectionIndex: Int?
  var help: LocalizedStringKey?
  var selectionAppearance: SelectionAppearance = .none
  var clip: HistoryItemDecorator?
  var hasNextClip = false
  @Default(.clipDividers) private var dividers
  @Default(.clipPadding) private var padding
  @Default(.clipFont) private var fontSize
  @Default(.clipLines) private var lines
  @Default(.clipSource) private var showSource
  @Default(.clipTimestamp) private var showTime

  // Complete description used when the row's visual content is hidden from accessibility.
  var accessibilityLabel: String = ""
  @ViewBuilder var title: () -> Title

  @Default(.showApplicationIcons) private var showIcons
  @Environment(AppState.self) private var appState
  @Environment(ModifierFlags.self) private var modifierFlags

  // Use the same selection number for the visible badge and accessibility value.
  private var displaySelectionIndex: String? {
    selectionIndex.map { "\($0 + 1)" }
  }

  @Default(.toolbarFooter) private var toolbar

  private var rowLabel: String {
    guard let clip, image == nil else { return accessibilityLabel }
    return clip.item.previewableText
  }

  private func originalText(_ clip: HistoryItemDecorator) -> Text {
    // The stored title flattens line breaks and can omit the middle of a clip.
    let source = clip.item.previewableText
    // Limit explicit breaks first so the tenth complete line needs no ellipsis.
    let original = lines > 0 ? source.split(
      maxSplits: lines, omittingEmptySubsequences: false, whereSeparator: \.isNewline
    ).prefix(lines).joined(separator: "\n") : source
    guard let highlighted = clip.attributedTitle else { return Text(verbatim: original) }
    if original == String(highlighted.characters) { return Text(highlighted) }
    var value = AttributedString(original)
    let query = appState.history.searchQuery
    if !query.isEmpty, let match = value.range(of: query, options: .caseInsensitive) {
      value[match].underlineStyle = .single
    }
    return Text(value)
  }

  var body: some View {
    HStack(spacing: 0) {
      if showIcons, let appIcon {
        VStack {
          Spacer(minLength: 0)
          AppImageView(appImage: appIcon, size: NSSize(width: 15, height: 15))
          Spacer(minLength: 0)
        }
        .padding(.leading, 4)
        .padding(.vertical, 5)
      }

      Spacer()
        .frame(width: showIcons ? 5 : 10)

      if let accessoryImage {
        Image(nsImage: accessoryImage)
          .accessibilityIdentifier("copy-history-item")
          .accessibilityHidden(true)
          .padding(.trailing, 5)
          .padding(.vertical, 5)
      }

      VStack(alignment: .leading, spacing: 3) {
        if let image {
          Image(nsImage: image)
            .accessibilityIdentifier("copy-history-item")
            .accessibilityHidden(true)
            .padding(.trailing, 5)
            .padding(.vertical, clip == nil ? 5 : 0)
        } else if let clip {
          originalText(clip)
            .accessibilityIdentifier("copy-history-item")
            .font(.system(size: CGFloat(fontSize)))
            .lineLimit(lines > 0 ? lines : nil)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.trailing, 5)
        } else {
          ListItemTitleView(attributedTitle: attributedTitle, lines: 1, title: title)
            .font(.body)
            .accessibilityHidden(true)
            .padding(.trailing, 5)
        }
        if let clip, showSource || showTime {
          HStack(spacing: 12) {
            if showSource, let name = clip.application { Text(verbatim: name) }
            if showTime {
              TimelineView(.periodic(from: .now, by: 60)) { _ in
                Text(clip.item.lastCopiedAt.formatted(.relative(presentation: .numeric, unitsStyle: .abbreviated)))
              }
            }
          }
          .font(.system(size: 12))
          .foregroundStyle(isSelected ? Color.primary.opacity(0.9) : Color.secondary)
          .lineLimit(1)
        }
      }
      .padding(.vertical, clip == nil ? 0 : CGFloat(padding))

      Spacer(minLength: 0)

      HStack(spacing: 5) {
        if let displaySelectionIndex {
          Text(displaySelectionIndex)
            .font(.caption)
            .frame(minWidth: 10, alignment: .center)
            .padding(3)
            .background(
              Color.secondary.opacity(isSelected ? 0.5 : 0.8),
              in: Capsule()
            )
            .foregroundStyle(Color.white)
            .accessibilityHidden(true)
        }

        if !shortcuts.isEmpty {
          ZStack(alignment: .trailing) {
            ForEach(shortcuts) { shortcut in
              let visible = shortcut.isVisible(shortcuts, modifierFlags.flags)
              KeyboardShortcutView(shortcut: shortcut)
                .opacity(visible ? 1 : 0)
                .accessibilityHidden(true)
                .frame(width: visible ? nil : 0)
            }
          }
        }
      }
      .padding(.trailing, 10)
    }
    .frame(minHeight: clip == nil && toolbar ? 44 : Popup.itemHeight)
    .overlay(alignment: .bottom) {
      if dividers && hasNextClip {
        Rectangle()
          .fill(Color(red: 0.36, green: 0.64, blue: 0.87).opacity(0.65))
          .frame(height: 1)
          .allowsHitTesting(false)
      }
    }
    .id(id)
    .frame(maxWidth: .infinity, alignment: .leading)
    .foregroundStyle(Color.primary)
    // macOS 26 broke hovering if no background is present.
    // The slight opacity white background is a workaround
    .background(
      isSelected ? Color.accentColor.opacity(0.30) : .white.opacity(0.001),
      in: selectionAppearance.rect(cornerRadius: Popup.cornerRadius)
    )
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(Text(verbatim: rowLabel))
    .accessibilityAddTraits(isSelected ? .isSelected : [])
    .accessibilityValue(Text(displaySelectionIndex ?? ""))
    .hoverSelectionId(selectionId)
    .help(help ?? "")
  }
}
