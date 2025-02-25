//
//  ShareView.swift
//  meanwhile
//
//  Created by Damien Lavizzo on 2/25/25.
//

import SwiftUI
import UIKit // used here to import Apple's built in components

struct ShareView: UIViewControllerRepresentable {
    let itemsToShare: [Any]
    
    func makeUIViewController(context: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(
            activityItems: itemsToShare,
            applicationActivities: nil
        )
        return controller
    }
    
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    class Coordinator: NSObject {
        var parent: ShareView
        
        init(_ parent: ShareView) {
            self.parent = parent
        }
    }
}
