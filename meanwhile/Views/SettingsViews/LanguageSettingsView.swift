//
//  LanguageSettingsView.swift
//  meanwhile
//
//  Created by Damien Lavizzo on 5/4/25.
//

import SwiftUI
import Combine

struct LanguageSettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var themeManager: ThemeManager
    @ObservedObject var languageManager: LanguageManager
    @State private var selectedLanguage: LanguageManager.Language
    @State private var showRestartAlert = false
    
    init(languageManager: LanguageManager) {
        self.languageManager = languageManager
        self._selectedLanguage = State(initialValue: languageManager.currentLanguage)
    }
    
    var body: some View {
        ZStack {
            themeManager.currentTheme.background
                .ignoresSafeArea()
            
            List {
                Section(header: Text("Choose Language".localized)) {
                    ForEach(LanguageManager.Language.allCases) { language in
                        Button(action: {
                            if selectedLanguage != language {
                                selectedLanguage = language
                                languageManager.setLanguage(language)
                                showRestartAlert = true
                            }
                        }) {
                            HStack {
                                Text(language.localizedName)
                                    .foregroundColor(themeManager.currentTheme.text)
                                
                                Spacer()
                                
                                if selectedLanguage == language {
                                    Image(systemName: "checkmark")
                                        .foregroundColor(themeManager.currentTheme.accent)
                                }
                            }
                        }
                        .listRowBackground(themeManager.currentTheme.elementBackground)
                    }
                }
                .listRowBackground(themeManager.currentTheme.elementBackground)
                
                Section(header: Text("Language Info".localized)) {
                    Text("Changing language will apply to the entire app. The app will refresh when language is changed.".localized)
                        .font(.caption)
                        .foregroundColor(themeManager.currentTheme.subtitle)
                }
                .listRowBackground(themeManager.currentTheme.elementBackground)
            }
            .scrollContentBackground(.hidden)
        }
        .navigationTitle("Language".localized)
        .navigationBarTitleDisplayMode(.inline)
        .preferredColorScheme(themeManager.colorScheme)
        .alert("Language Changed".localized, isPresented: $showRestartAlert) {
            Button("OK".localized, role: .cancel) {
                // Dismiss alert
                showRestartAlert = false
            }
        } message: {
            Text("The app language has been changed to \(selectedLanguage.localizedName). The app will refresh to apply changes.".localized)
        }
        .onDisappear {
            // When navigating away, make sure language changes are applied
            if languageManager.currentLanguage != selectedLanguage {
                languageManager.setLanguage(selectedLanguage)
            }
        }
    }
}

#Preview {
    NavigationView {
        LanguageSettingsView(languageManager: LanguageManager.shared)
            .environmentObject(ThemeManager.shared)
    }
} 