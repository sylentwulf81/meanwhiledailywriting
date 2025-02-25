//
//  AboutMeanwhileView.swift
//  meanwhile
//
//  Created by Damien Lavizzo on 2/25/25.
//

import SwiftUI

struct AboutView: View {
    // device information
    let appName: String = "Meanwhile"
    let appVersion: String = "0.1.1-alpha"
    let modelName = "iPhone 16"
    let modelNumber = "A3081LL/A"
    let serialNumber = "K44M2GQGYW"
    
    var body: some View {
        List {
            // non-tappable row
            HStack {
                Text("Name")
                Spacer()
                Text(appName)
                    .foregroundColor(.secondary)
            }
            
            // tappable row using NavigationLink (display new view in place)
            NavigationLink(destination: AppVersionView(version: appVersion)) {
                HStack {
                    Text("App Version")
                    Spacer()
                    Text(appVersion)
                        .foregroundColor(.secondary)
                }
            }
        }
        .navigationTitle("App Version")
    }
}

// multiple views can be defined within a file
// however for best practices, only sub-views of the main view should be defined this way

struct AppVersionView: View {
    let version: String
    
    var body: some View {
        List {
            Section(header: Text("Current Version")) {
                HStack {
                    Text("Version:")
                    Spacer()
                    Text(version)
                        .foregroundColor(.secondary)
                }
            }
            
            Section(header: Text("What's New in Version \(version)")) {
                Text("• Enhanced privacy features")
                Text("• Performance improvements")
                Text("• Security updates")
            }
        }
        .navigationTitle("App Version")
    }
}

#Preview {
    AboutView()
}
