import SwiftUI

struct CloudButtonView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @EnvironmentObject var viewModel: WritingViewModel
    
    let icon: String
    let title: String
    let isLoading: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack {
                if isLoading {
                    SwiftUI.ProgressView()
                        .progressViewStyle(.circular)
                        .tint(themeManager.currentTheme.accent)
                    Text("\(title)...")
                } else {
                    Image(systemName: icon)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(width: 20, height: 20)
                    Text(title)
                }
            }
        }
    }
} 