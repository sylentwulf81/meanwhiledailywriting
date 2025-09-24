//
//  AboutDavidLynchView.swift
//  meanwhile
//
//  Created by Damien Lavizzo on 2/25/25.
//

import SwiftUI
import UIKit

let davidLynchImageName = "DavidLynch_2016"

struct AboutInspirationView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @Environment(\.horizontalSizeClass) var horizontalSizeClass // Use size class for more robust check

    // Determine if it's an iPad-like layout (Regular width)
    private var isIPadLayout: Bool {
        horizontalSizeClass == .regular
    }
    
    var body: some View {
        ZStack {
            themeManager.currentTheme.background
            
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Image(davidLynchImageName)
                        .resizable()
                        .scaledToFit()
                        .frame(maxWidth: isIPadLayout ? 500 : .infinity) // Limit width on wider layouts
                        .cornerRadius(20)
                        .shadow(radius: 15)
                        .frame(maxWidth: .infinity, alignment: .center) // Center the potentially smaller image within the VStack
                    
                    Text("David Lynch")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                        .foregroundColor(themeManager.currentTheme.title)
                        .frame(maxWidth: .infinity, alignment: .center)
                    
                    Text("1946 - 2025")
                        .font(.title)
                        .fontWeight(.bold)
                        .foregroundColor(themeManager.currentTheme.title)
                        .frame(maxWidth: .infinity, alignment: .center)
                    
                    Text("\"Ideas are everything. We are nothing without ideas. So I go where the ideas lead.\"")
                        .italic()
                        .foregroundColor(themeManager.currentTheme.text)
                        .frame(maxWidth: .infinity, alignment: .center)
                    
                    Divider()
                        .background(themeManager.currentTheme.accent)
                    
                    Text("Inspiration")
                        .font(.headline)
                        .fontWeight(.bold)
                        .foregroundColor(themeManager.currentTheme.title)
                        .padding(.horizontal)
                        .frame(maxWidth: .infinity, alignment: .center)
                    
                    Text("**Meanwhile...** was inspired in part by the life and works of David Lynch. Lynch was a highly acclaimed American filmmaker known for his surreal, dreamlike, and often unsettling visual style.")
                        .font(.body)
                        .foregroundColor(themeManager.currentTheme.text)
                        .padding(.horizontal)
                    
                    Text("David Lynch believed that having a daily practice of some kind is essential to leading a creative and fulfilling life. The daily practice he chose was Transcendental Meditation. He would often say that his best ideas came to him while meditating - that deep in his subconcious he would catch ideas like fish, and bring them back up to the surface.")
                        .font(.body)
                        .foregroundColor(themeManager.currentTheme.text)
                        .padding(.horizontal)
                    
                    Text("In that spirit, we developed **Meanwhile...** in the hopes that it would encourage and inspire other creatives to develop a daily practice of writing.")
                        .font(.body)
                        .foregroundColor(themeManager.currentTheme.text)
                        .padding(.horizontal)
                    
                    Text("The developers would like to dedicate this app, and whatever creativity it inspires, to David Lynch and his fans.")
                        .font(.body)
                        .foregroundColor(themeManager.currentTheme.text)
                        .padding(.horizontal)
                    
                    Text("May everyone be happy. \nMay everyone be free of disease. \nMay auspiciousness be seen everywhere. \nMay suffering belong to no-one. \nPeace.\n\n – David Lynch")
                        .italic()
                        .foregroundColor(themeManager.currentTheme.text)
                        .frame(maxWidth: .infinity, alignment: .center)
                    
                    Divider()
                        .background(themeManager.currentTheme.accent)
                    
                    VStack() {
                        Text("Meanwhile... is not directly or indirectly associated with David Lynch, The David Lynch Foundation, Asymmetrical Productions, or any related entities thereof. References to such do not imply affiliation or endorsement of this product by any of the aforementioned persons or organizations.")
                            .italic()
                            .font(.caption)
                            .foregroundColor(themeManager.currentTheme.subtitle)
                    }
                }
                .padding()
            }
        }
        .background(themeManager.effectiveTheme.background)
        .navigationTitle("Our Inspiration")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    AboutInspirationView()
        .environmentObject(ThemeManager())
}
