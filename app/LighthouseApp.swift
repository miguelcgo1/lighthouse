import SwiftUI
import SwiftData
import WidgetKit

@main
struct LighthouseApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    
    let modelContainer: ModelContainer
    
    init() {
        let schema = Schema([Entry.self, Settings.self, CustomCategory.self, QuietBlock.self, JournalEntry.self])
        
        do {
            let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
            modelContainer = try ModelContainer(for: schema, configurations: [config])
        } catch {
            Self.deleteStoreFiles()
            
            do {
                let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
                modelContainer = try ModelContainer(for: schema, configurations: [config])
            } catch {
                fatalError("Failed to initialize ModelContainer: \(error)")
            }
        }
    }
    
    private static func deleteStoreFiles() {
        var storeURLs: [URL] = []
        
        storeURLs.append(URL.applicationSupportDirectory.appending(path: "default.store"))
        
        if let groupURL = FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: "group.com.mglezfdez.lighthouse"
        ) {
            storeURLs.append(groupURL.appending(path: "Library/Application Support/default.store"))
        }
        
        for base in storeURLs {
            for suffix in ["", "-wal", "-shm"] {
                let fileURL = URL(fileURLWithPath: base.path() + suffix)
                try? FileManager.default.removeItem(at: fileURL)
            }
        }
    }
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .onAppear {
                    appDelegate.modelContainer = modelContainer
                    WidgetDataManager.shared.refreshWidget(from: modelContainer.mainContext)
                }
        }
        .modelContainer(modelContainer)
    }
}

extension WidgetDataManager {
    @MainActor
    func refreshWidget(from context: ModelContext) {
        let startOfDay = Calendar.current.startOfDay(for: Date())
        let descriptor = FetchDescriptor<Entry>(
            predicate: #Predicate { $0.timestamp >= startOfDay }
        )
        
        guard let entries = try? context.fetch(descriptor) else { return }
        
        var mins: [String: (color: String, minutes: Int)] = [:]
        for entry in entries {
            if let existing = mins[entry.categoryName] {
                mins[entry.categoryName] = (existing.color, existing.minutes + entry.durationMinutes)
            } else {
                mins[entry.categoryName] = (entry.categoryColor, entry.durationMinutes)
            }
        }
        
        let categoryData = mins.map { (categoryName: $0.key, categoryColor: $0.value.color, minutes: $0.value.minutes) }
            .sorted { $0.minutes > $1.minutes }
        
        updateFromEntries(categoryData)
        WidgetCenter.shared.reloadAllTimelines()
    }
}
