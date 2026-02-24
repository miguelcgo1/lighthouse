import SwiftUI
import SwiftData

@main
struct LighthouseApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    
    let modelContainer: ModelContainer
    
    init() {
        do {
            let schema = Schema([Entry.self, Settings.self, CustomCategory.self, QuietBlock.self, JournalEntry.self])
            let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
            modelContainer = try ModelContainer(for: schema, configurations: [config])
        } catch {
            // If migration fails, delete old data and start fresh
            let url = URL.applicationSupportDirectory.appending(path: "default.store")
            try? FileManager.default.removeItem(at: url)
            
            do {
                let schema = Schema([Entry.self, Settings.self, CustomCategory.self, QuietBlock.self, JournalEntry.self])
                let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
                modelContainer = try ModelContainer(for: schema, configurations: [config])
            } catch {
                fatalError("Failed to initialize ModelContainer: \(error)")
            }
        }
    }
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .onAppear {
                    appDelegate.modelContainer = modelContainer
                }
        }
        .modelContainer(modelContainer)
    }
}
