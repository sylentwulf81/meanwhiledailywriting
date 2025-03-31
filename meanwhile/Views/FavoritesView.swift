//
//  FavoritesView.swift
//  meanwhile
//
//  Created by Damien Lavizzo on 2/26/25.
//

import SwiftUI;
import Combine;
import Foundation;

struct FavoritesView: View {
    @ObservedObject var viewModel: WritingViewModel
    @EnvironmentObject var themeManager: ThemeManager
    @State private var searchText = ""
    @State private var selectedFilter: EntryFilter = .all
    
    // Add filter enum
    private enum EntryFilter: String, CaseIterable {
        case all = "All"
        case dailyHabit = "Daily Habit"
        case storyteller = "Storyteller"
    }
    
    private var filteredFavorites: [WritingEntry] {
        var entries = viewModel.entries.filter { $0.isFavorite }
        
        // Apply mode filter
        switch selectedFilter {
        case .dailyHabit:
            entries = entries.filter { $0.writingMode == .dailyHabit }
        case .storyteller:
            entries = entries.filter { $0.writingMode == .storyteller }
        case .all:
            break
        }
        
        // Apply search filter
        if !searchText.isEmpty {
            entries = entries.filter {
                $0.content.localizedCaseInsensitiveContains(searchText) ||
                $0.prompt.localizedCaseInsensitiveContains(searchText)
            }
        }
        
        return entries.sorted { $0.date > $1.date }
    }
    
    // Group entries by month
    private var groupedEntries: [String: [WritingEntry]] {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM yyyy"
        
        return Dictionary(grouping: filteredFavorites) { entry in
            formatter.string(from: entry.date)
        }
    }
    
    // Sort months in descending order
    private var sortedMonths: [String] {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM yyyy"
        
        return groupedEntries.keys.sorted { month1, month2 in
            if let date1 = formatter.date(from: month1),
               let date2 = formatter.date(from: month2) {
                return date1 > date2
            }
            return month1 > month2
        }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Title in same position/style as EntriesTab
            Text("Collection")
                .font(.largeTitle)
                .fontWeight(.bold)
                .foregroundColor(themeManager.currentTheme.title)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal)
                .padding(.top)
                .background(themeManager.currentTheme.background)
            
            if !filteredFavorites.isEmpty {
                searchBar
            }
            
            if filteredFavorites.isEmpty {
                emptyCollectionView
            } else {
                collectionList
            }
        }
        .background(themeManager.currentTheme.background)
        .navigationBarHidden(true)
    }
    
    private var searchBar: some View {
        HStack(spacing: 8) {
            // Search field
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(themeManager.currentTheme.subtitle)
                    .font(.system(size: 14))
                    .padding(.leading, 4)
                
                TextField("Search collection...", text: $searchText)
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
            .background(glassBackground)
            .cornerRadius(10)
            .overlay(
                RoundedRectangle(cornerRadius: 10)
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
                .background(glassBackground)
                .cornerRadius(10)
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(themeManager.currentTheme.subtitle.opacity(0.15), lineWidth: 0.5)
                )
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
    }
    
    // Reusable glass background effect
    private var glassBackground: some View {
        ZStack {
            // Base color with transparency
            themeManager.currentTheme.elementBackground.opacity(0.4)
            
            if #available(iOS 15.0, *) {
                // Modern glass effect
                Rectangle()
                    .fill(themeManager.currentTheme.background.opacity(0.3))
                    .blur(radius: 2)
                    .background(.ultraThinMaterial)
            } else {
                // Fallback for earlier iOS versions
                themeManager.currentTheme.elementBackground.opacity(0.7)
            }
        }
    }
    
    private var collectionList: some View {
        List {
            ForEach(sortedMonths, id: \.self) { month in
                Section(header: monthHeaderView(month)) {
                    ForEach(groupedEntries[month] ?? []) { entry in
                        NavigationLink(destination: EntryDetailView(entry: entry, viewModel: viewModel)) {
                            entryRowView(entry)
                        }
                        .buttonStyle(PlainButtonStyle())
                        .listRowBackground(themeManager.currentTheme.background)
                    }
                }
                .listSectionSeparator(.hidden)
                .textCase(nil) // Prevent automatic uppercasing
            }
        }
        .padding(.bottom, 70) // Increased padding to avoid content being hidden by TabView
        .background(themeManager.currentTheme.background)
        .scrollContentBackground(.hidden)
        .listStyle(PlainListStyle())
        .onAppear {
            UITableView.appearance().sectionHeaderTopPadding = 0
        }
    }
    
    private func monthHeaderView(_ month: String) -> some View {
        Text(month)
            .font(.headline)
            .foregroundColor(themeManager.currentTheme.title)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.leading)
            .padding(.vertical, 8)
            .listRowInsets(EdgeInsets())
            .background(themeManager.currentTheme.background)
    }
    
    private var emptyCollectionView: some View {
        VStack(spacing: 20) {
            Image(systemName: "star.slash")
                .font(.system(size: 50))
                .foregroundColor(themeManager.currentTheme.subtitle)
                .padding(.bottom, 10)
            
            Text("Nothing In Your Collection Yet")
                .font(.title3)
                .fontWeight(.semibold)
                .foregroundColor(themeManager.currentTheme.title)
            
            Text("To add to your collection, open any entry and tap the star icon in the top right corner.")
                .multilineTextAlignment(.center)
                .foregroundColor(themeManager.currentTheme.subtitle)
                .padding(.horizontal, 30)
        }
        .padding(.top, 60)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(themeManager.currentTheme.background)
    }
    
    private func entryRowView(_ entry: WritingEntry) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            // Date row
            Text(entry.date.formatted(date: .abbreviated, time: .omitted))
                .font(.subheadline)
                .foregroundColor(themeManager.currentTheme.subtitle)
            
            Divider()
                .background(themeManager.currentTheme.subtitle.opacity(0.2))
                .padding(.vertical, 4)
            
            // Preview of content (now more prominent)
            let previewText = entry.content.prefix(100).trimmingCharacters(in: .whitespacesAndNewlines)
            if !previewText.isEmpty {
                Text(previewText)
                    .font(.headline)
                    .foregroundColor(themeManager.currentTheme.text)
                    .lineLimit(2)
            }
            
            // Prompt row (now less prominent)
            Text(entry.prompt)
                .font(.subheadline)
                .foregroundColor(themeManager.currentTheme.subtitle)
                .lineLimit(2)
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 16)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(themeManager.currentTheme.background))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .strokeBorder(themeManager.currentTheme.subtitle.opacity(0.2), lineWidth: 1.5)
                )
        )
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
    }
}
