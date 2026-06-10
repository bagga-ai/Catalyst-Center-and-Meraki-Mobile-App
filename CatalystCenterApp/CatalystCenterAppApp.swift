//
//  CatalystCenterAppApp.swift
//  CatalystCenterApp
//
//  Created by Prabhjit Singh Bagga on 2/28/26.
//

import SwiftUI

@main
struct CatalystCenterAppCLUSApp: App {
    @AppStorage("appTheme") private var storedTheme = AppTheme.system.rawValue

    var body: some Scene {
        WindowGroup {
            ContentView()
                .preferredColorScheme(AppTheme(rawValue: storedTheme)?.colorScheme)
        }
    }
}
