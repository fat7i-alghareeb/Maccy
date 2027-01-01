import Defaults
import SwiftUI

struct HistoryListView: View {
  @Binding var searchQuery: String
  @FocusState.Binding var searchFocused: Bool

  @Environment(AppState.self) private var appState
  @Environment(ModifierFlags.self) private var modifierFlags
  @Environment(\.scenePhase) private var scenePhase

  @Default(.showFooter) private var showFooter

  private func tab(_ title: LocalizedStringKey, pins: Bool) -> some View {
    let selected = appState.history.showingPins == pins
    return Button {
      appState.history.showingPins = pins
    } label: {
      Text(title)
        .fontWeight(selected ? .semibold : .regular)
        .frame(maxWidth: .infinity, minHeight: 28)
        .background(selected ? Color.primary.opacity(0.12) : .clear, in: RoundedRectangle(cornerRadius: 6))
        .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .focusable(false)
    .accessibilityAddTraits(selected ? .isSelected : [])
  }

  var body: some View {
    let history = appState.history
    let scrollTopPadding = Popup.verticalSeparatorPadding
    let scrollBottomPadding = showFooter ? Popup.verticalSeparatorPadding : Popup.verticalSeparatorPadding - 1

    VStack(spacing: 6) {
      HStack(spacing: 2) {
        tab("Pinned", pins: true)
        tab("History", pins: false)
      }
      .padding(2)
      .background(.quaternary, in: RoundedRectangle(cornerRadius: 8))
      .onChange(of: history.showingPins) {
        searchFocused = true
        appState.navigator.highlightFirst()
        appState.popup.needsResize = true
      }

      if let stack = history.pasteStack, !stack.items.isEmpty {
        PasteStackView(stack: stack)
      }
    }
    .padding(.top, 4)
    .readHeight(appState, into: \.popup.extraTopHeight)

    ScrollView {
      ScrollViewReader { proxy in
        VStack(spacing: 0) {
          if history.activeList.items.isEmpty {
            Text(searchQuery.isEmpty
              ? (history.showingPins ? "No pinned clips" : "No clipboard history")
              : "No matching clips")
              .foregroundStyle(.secondary)
              .padding()
          } else if history.showingPins {
            PinsView(items: history.pinnedItems)
          } else {
            MultipleSelectionListView(items: history.unpinnedItems) { previous, item, next, index in
              HistoryItemView(item: item, previous: previous, next: next, index: index)
            }
          }
        }
        .padding(.top, scrollTopPadding)
        .padding(.bottom, scrollBottomPadding)
        .task(id: appState.navigator.scrollTarget) {
          guard appState.navigator.scrollTarget != nil else { return }

          try? await Task.sleep(for: .milliseconds(10))
          guard !Task.isCancelled else { return }

          if let selection = appState.navigator.scrollTarget {
            proxy.scrollTo(selection)
            appState.navigator.scrollTarget = nil
          }
        }
        .onChange(of: scenePhase) {
          if scenePhase == .active {
            searchFocused = true
            appState.navigator.isKeyboardNavigating = true
            history.showingPins = false
            history.enforceRetention()
            appState.navigator.highlightFirst()
            appState.preview.enableAutoOpen()
            appState.preview.resetAutoOpenSuppression()
            appState.preview.startAutoOpen()
          } else {
            modifierFlags.flags = []
            appState.navigator.isKeyboardNavigating = true
            appState.preview.cancelAutoOpen()
          }
        }
        // Calculate the total height inside a scroll view.
        .background {
          GeometryReader { geo in
            Color.clear
              .task(id: appState.popup.needsResize) {
                try? await Task.sleep(for: .milliseconds(10))
                guard !Task.isCancelled else { return }

                if appState.popup.needsResize {
                  appState.popup.resize(height: geo.size.height)
                }
              }
          }
        }
      }
      .contentMargins(.leading, 10, for: .scrollIndicators)
      .contentMargins(.top, scrollTopPadding, for: .scrollIndicators)
      .contentMargins(.bottom, scrollBottomPadding, for: .scrollIndicators)
    }
    .accessibilityIdentifier("history-scroll-view")
  }
}
