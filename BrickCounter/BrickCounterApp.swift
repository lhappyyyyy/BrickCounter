import SwiftUI

@main
struct BrickCounterApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        // No visible window — everything is in the menu bar via AppDelegate
        Settings {
            Text("搬砖计设置")
                .frame(width: 200, height: 100)
        }
    }
}
