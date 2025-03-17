import SwiftUI

struct SearchFilterBar: View {
    @EnvironmentObject var themeManager: ThemeManager
    @Binding var searchText: String
    @Binding var selectedFilter: EntryFilter
    let isVisible: Bool
    
    var body: some View {
        HStack(spacing: 12) {
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(themeManager.currentTheme.subtitle)
                
                TextField("Search entries...".localized, text: $searchText)
                    .foregroundColor(themeManager.currentTheme.text)
                
                if !searchText.isEmpty {
                    Button(action: {
                        searchText = ""
                    }) {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(themeManager.currentTheme.subtitle)
                    }
                }
            }
            .padding(8)
            .background(themeManager.currentTheme.elementBackground)
            .cornerRadius(8)
            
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
                HStack {
                    Image(systemName: "line.3.horizontal.decrease.circle")
                        .foregroundColor(themeManager.currentTheme.accent)
                    Text(selectedFilter.rawValue)
                        .foregroundColor(themeManager.currentTheme.text)
                }
                .padding(8)
                .background(themeManager.currentTheme.elementBackground)
                .cornerRadius(8)
            }
        }
        .padding(.horizontal)
        .padding(.top, 8)
        .opacity(isVisible ? 1 : 0)
    }
} 