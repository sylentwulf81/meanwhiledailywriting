//
//  String+Localization.swift
//  meanwhile
//
//  Created by Damien Lavizzo on 5/4/25.
//

import Foundation

extension String {
    // Returns a localized version of the string
    var localized: String {
        return NSLocalizedString(self, comment: "")
    }
    
    // Returns a localized version of the string with format arguments
    func localized(with arguments: CVarArg...) -> String {
        return String(format: self.localized, arguments: arguments)
    }
} 