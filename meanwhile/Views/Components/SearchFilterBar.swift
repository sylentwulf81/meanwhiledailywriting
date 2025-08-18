import SwiftUI

struct SearchFilterBar: View {
    @EnvironmentObject var themeManager: ThemeManager
    @Binding var searchText: String
    @Binding var selectedFilter: EntryFilter
    @Binding var isFavoritedOnly: Bool
    let isVisible: Bool
    
    var body: some View {
        HStack(spacing: 8) {
            // Search field
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(themeManager.currentTheme.subtitle)
                    .font(.system(size: 14))
                    .padding(.leading, 4)
                
                TextField("Search entries...", text: $searchText)
                    .foregroundColor(themeManager.currentTheme.text)
                    .font(.system(size: 14))
                    .disableAutocorrection(true)
                
                if !searchText.isEmpty {
                    Button(action: {
                        searchText = ""
                    }) {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(themeManager.currentTheme.subtitle)
                            .font(.system(size: 14))
                    }
                    .padding(.trailing, 4)
                }
            }
            .padding(.vertical, 8)
            .background(.ultraThinMaterial)
            .cornerRadius(10)
            .overlay(
                RoundedRectangle(cornerRadius: 15)
                    .stroke(themeManager.currentTheme.subtitle.opacity(0.15), lineWidth: 0.5)
            )
            
            // Filter menu
            Menu {
                ForEach(EntryFilter.allCases, id: \.self) { filter in
                    Button(action: {
                        selectedFilter = filter
                    }) {
                        HStack {
                            Text(filter.rawValue)
                            if selectedFilter == filter {
                                Image(systemName: "checkmark")
                            }
                        }
                    }
                }
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "line.3.horizontal.decrease.circle")
                        .foregroundColor(themeManager.currentTheme.accent)
                        .font(.system(size: 14))
                    
                    Text(selectedFilter.rawValue)
                        .foregroundColor(themeManager.currentTheme.text)
                        .font(.system(size: 13))
                }
                .padding(.vertical, 8)
                .padding(.horizontal, 10)
                .background(.ultraThinMaterial)
                .cornerRadius(10)
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(themeManager.currentTheme.subtitle.opacity(0.15), lineWidth: 0.5)
                )
            }
            
            // Favorited toggle
            Button(action: {
                isFavoritedOnly.toggle()
            }) {
                Image(systemName: isFavoritedOnly ? "star.fill" : "star")
                    .foregroundColor(isFavoritedOnly ? themeManager.currentTheme.accent : themeManager.currentTheme.subtitle)
                    .font(.system(size: 18, weight: .semibold))
                    .padding(.vertical, 8)
                    .padding(.horizontal, 10)
                    .background(.ultraThinMaterial)
                    .cornerRadius(10)
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(themeManager.currentTheme.subtitle.opacity(0.15), lineWidth: 0.5)
                    )
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
        .opacity(isVisible ? 1 : 0)
        .animation(.easeInOut(duration: 0.2), value: isVisible)
    }
} 
