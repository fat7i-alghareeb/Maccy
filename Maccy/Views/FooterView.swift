import Defaults
import SwiftUI

struct FooterView: View {
  @Bindable var footer: Footer

  @Environment(AppState.self) private var appState
  @Environment(ModifierFlags.self) private var modifierFlags
  @Default(.showFooter) private var showFooter
  @Default(.toolbarFooter) private var toolbar
  @State private var showClear = true
  @State private var showClearAll = false

  var clearAllModifiersPressed: Bool {
    let clearModifiers = footer.items[0].shortcuts.first?.modifierFlags ?? []
    let clearAllModifiers = footer.items[1].shortcuts.first?.modifierFlags ?? []
    return !modifierFlags.flags.isEmpty
      && !modifierFlags.flags.isSubset(of: clearModifiers)
      && modifierFlags.flags.isSubset(of: clearAllModifiers)
  }

  var body: some View {
    VStack(spacing: 0) {
      if !toolbar {
        Divider()
          .padding(.horizontal, Popup.horizontalSeparatorPadding)
          .padding(.bottom, Popup.verticalSeparatorPadding)
      }

      let layout = toolbar ? AnyLayout(HStackLayout(spacing: 4)) : AnyLayout(VStackLayout(spacing: 0))
      layout {
        ZStack {
          FooterItemView(item: footer.items[0])
            .invisible(!showClear)
          FooterItemView(item: footer.items[1])
            .invisible(!showClearAll)
        }
        .onChange(of: modifierFlags.flags) {
          if clearAllModifiersPressed {
            showClear = false
            showClearAll = true
            footer.items[0].isVisible = false
            footer.items[1].isVisible = true
            if appState.footer.selectedItem == footer.items[0] {
              appState.navigator.select(footerItem: footer.items[1])
            }
          } else {
            showClear = true
            showClearAll = false
            footer.items[0].isVisible = true
            footer.items[1].isVisible = false
            if appState.footer.selectedItem == footer.items[1] {
              appState.navigator.select(footerItem: footer.items[0])
            }
          }
        }

        if toolbar { Spacer(minLength: 0) }
        ForEach(footer.items.suffix(from: 2)) { item in
          FooterItemView(item: item)
        }
      }
      .padding(.vertical, toolbar ? 2 : 0)
      .background {
        if toolbar {
          Color(red: 0.118, green: 0.118, blue: 0.126)
            .overlay(alignment: .top) { Color.white.opacity(0.35).frame(height: 1) }
            .padding(.horizontal, -Popup.horizontalPadding)
            .padding(.bottom, -Popup.verticalPadding)
        }
      }
    }
    .invisible(!showFooter)
    .frame(maxHeight: showFooter ? nil : 0)
    .padding(.bottom, showFooter ? Popup.verticalPadding : 0)
    .readHeight(appState, into: \.popup.footerHeight)
  }
}
