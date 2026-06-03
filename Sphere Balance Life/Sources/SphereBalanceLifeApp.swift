import SwiftUI
import Combine
import AudioToolbox

@main
struct SphereBalanceLifeApp: App {
    @StateObject private var store = AppStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .preferredColorScheme(.dark)
        }
    }
}

enum LifeCategory: String, CaseIterable, Identifiable, Codable {
    case work
    case study
    case personal
    case relationships

    var id: String { rawValue }

    var title: String {
        switch self {
        case .work: "Work"
        case .study: "Study"
        case .personal: "Personal"
        case .relationships: "Relationships"
        }
    }

    var icon: String {
        switch self {
        case .work: "briefcase.fill"
        case .study: "books.vertical.fill"
        case .personal: "figure.mind.and.body"
        case .relationships: "heart.fill"
        }
    }

    var symbolText: String {
        switch self {
        case .work: "💼"
        case .study: "📚"
        case .personal: "🧘"
        case .relationships: "♥"
        }
    }

    var color: Color {
        switch self {
        case .work: Color(red: 0.24, green: 0.42, blue: 1.0)
        case .study: Color(red: 1.0, green: 0.72, blue: 0.05)
        case .personal: Color(red: 0.0, green: 0.86, blue: 0.45)
        case .relationships: Color(red: 1.0, green: 0.29, blue: 0.74)
        }
    }
}

enum EnergyWeight: Int, CaseIterable, Identifiable, Codable {
    case small = 1
    case medium = 2
    case large = 3

    var id: Int { rawValue }
    var energy: Int { rawValue * 10 }

    var title: String {
        switch self {
        case .small: "Small Energy"
        case .medium: "Medium Energy"
        case .large: "Large Energy"
        }
    }

    var subtitle: String {
        switch self {
        case .small: "Quick task"
        case .medium: "Regular task"
        case .large: "Big task"
        }
    }
}

enum RepeatRule: String, CaseIterable, Identifiable, Codable {
    case once
    case daily
    case weekly

    var id: String { rawValue }

    var title: String {
        switch self {
        case .once: "Once"
        case .daily: "Daily"
        case .weekly: "Weekly"
        }
    }
}

enum TaskFilter: String, CaseIterable, Identifiable {
    case active
    case today
    case upcoming
    case repeating

    var id: String { rawValue }

    var title: String {
        switch self {
        case .active: "Active"
        case .today: "Today"
        case .upcoming: "Upcoming"
        case .repeating: "Repeating"
        }
    }
}

struct LifeTask: Identifiable, Codable, Equatable {
    var id = UUID()
    var title: String
    var category: LifeCategory
    var weight: EnergyWeight
    var deadline: Date?
    var repeatRule: RepeatRule
    var note: String
    var createdAt = Date()
    var completedAt: Date?

    var isCompleted: Bool { repeatRule == .once && completedAt != nil }
    var lastCompletedAt: Date? { completedAt }
}

struct CompletionRecord: Identifiable, Codable, Equatable {
    var id = UUID()
    var taskTitle: String
    var category: LifeCategory
    var weight: EnergyWeight
    var completedAt: Date
}

enum ShopKind: String, CaseIterable, Identifiable, Codable {
    case reservoirs
    case spheres
    case sounds

    var id: String { rawValue }

    var title: String {
        switch self {
        case .reservoirs: "Reservoirs"
        case .spheres: "Spheres"
        case .sounds: "Sounds"
        }
    }
}

struct ShopItem: Identifiable, Codable, Equatable {
    var id: String
    var kind: ShopKind
    var name: String
    var price: Int
    var assetName: String
    var tintHex: String
}

struct UserSettings: Codable, Equatable {
    var hasSeenOnboarding = false
    var notificationsEnabled = true
    var soundsEnabled = true
    var backupEnabled = true
    var energyBalance = 100
    var ownedShopItemIDs: Set<String> = ["classic_glass", "plinko_balls", "crystal_chimes"]
    var appliedReservoirID = "classic_glass"
    var appliedSphereID = "plinko_balls"
    var appliedSoundID = "crystal_chimes"
}

struct PersistedState: Codable {
    var tasks: [LifeTask]
    var completionRecords: [CompletionRecord]
    var settings: UserSettings
}

@MainActor
final class AppStore: ObservableObject {
    @Published var tasks: [LifeTask] = []
    @Published var completionRecords: [CompletionRecord] = []
    @Published var settings = UserSettings()
    @Published var storageErrorMessage: String?
    @Published var successMessage: String?

    let shopItems: [ShopItem] = [
        .init(id: "classic_glass", kind: .reservoirs, name: "Classic Glass", price: 0, assetName: "shop_reservoir_classic_glass", tintHex: "6E49FF"),
        .init(id: "neon_tubes", kind: .reservoirs, name: "Neon Tubes", price: 50, assetName: "shop_reservoir_neon_tubes", tintHex: "54D8FF"),
        .init(id: "alchemist_vials", kind: .reservoirs, name: "Alchemist Vials", price: 75, assetName: "shop_reservoir_alchemist_vials", tintHex: "F0A000"),
        .init(id: "cosmic_crystal", kind: .reservoirs, name: "Cosmic Crystal", price: 100, assetName: "shop_reservoir_cosmic_crystal", tintHex: "E65BE8"),
        .init(id: "plinko_balls", kind: .spheres, name: "Plinko Balls", price: 0, assetName: "shop_sphere_plinko_balls", tintHex: "8D5BFF"),
        .init(id: "stardust", kind: .spheres, name: "Stardust", price: 40, assetName: "shop_sphere_stardust", tintHex: "FFD026"),
        .init(id: "water_droplets", kind: .spheres, name: "Water Droplets", price: 60, assetName: "shop_sphere_water_droplets", tintHex: "4CC7FF"),
        .init(id: "nebula_orbs", kind: .spheres, name: "Nebula Orbs", price: 80, assetName: "shop_sphere_nebula_orbs", tintHex: "FF65DC"),
        .init(id: "crystal_chimes", kind: .sounds, name: "Crystal Chimes", price: 0, assetName: "shop_sound_crystal_chimes", tintHex: "B062FF"),
        .init(id: "flowing_water", kind: .sounds, name: "Flowing Water", price: 30, assetName: "shop_sound_flowing_water", tintHex: "48D1FF"),
        .init(id: "space_ambient", kind: .sounds, name: "Space Ambient", price: 40, assetName: "shop_sound_space_ambient", tintHex: "6E9BFF")
    ]

    private var stateURL: URL {
        let folder = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first ?? URL(fileURLWithPath: NSTemporaryDirectory())
        return folder.appendingPathComponent("sphere_balance_life_state.json")
    }

    init() {
        load()
    }

    func load() {
        do {
            guard FileManager.default.fileExists(atPath: stateURL.path) else {
                seedInitialTasks()
                save()
                return
            }
            let data = try Data(contentsOf: stateURL)
            let state = try JSONDecoder.appDecoder.decode(PersistedState.self, from: data)
            tasks = state.tasks
            completionRecords = state.completionRecords
            settings = state.settings
        } catch {
            storageErrorMessage = "We could not load your saved balance. A fresh local state is available."
            seedInitialTasks()
        }
    }

    func save() {
        do {
            let state = PersistedState(tasks: tasks, completionRecords: completionRecords, settings: settings)
            let data = try JSONEncoder.appEncoder.encode(state)
            try data.write(to: stateURL, options: [.atomic])
        } catch {
            storageErrorMessage = "Your changes could not be saved. Please try again after reopening the app."
        }
    }

    func finishOnboarding() {
        settings.hasSeenOnboarding = true
        save()
    }

    func addTask(_ task: LifeTask) {
        tasks.insert(task, at: 0)
        successMessage = "Task saved"
        save()
    }

    func updateTask(_ task: LifeTask) {
        guard let index = tasks.firstIndex(where: { $0.id == task.id }) else { return }
        tasks[index] = task
        successMessage = "Task updated"
        save()
    }

    func deleteTask(_ task: LifeTask) {
        tasks.removeAll { $0.id == task.id }
        successMessage = "Task deleted"
        save()
    }

    func completeTask(_ task: LifeTask) {
        guard let index = tasks.firstIndex(where: { $0.id == task.id }) else { return }
        guard canComplete(tasks[index]) else {
            storageErrorMessage = "This task has already generated Energy for its current period."
            return
        }
        let now = Date()
        completionRecords.insert(.init(taskTitle: task.title, category: task.category, weight: task.weight, completedAt: now), at: 0)
        settings.energyBalance += task.weight.energy

        if task.repeatRule == .once {
            tasks[index].completedAt = now
        } else {
            tasks[index].completedAt = now
            tasks[index].deadline = shiftedDeadline(from: task.deadline ?? now, rule: task.repeatRule)
        }

        successMessage = "+\(task.weight.energy) Energy"
        if settings.soundsEnabled {
            CompletionSoundPlayer.play(soundItemID: settings.appliedSoundID)
        }
        save()
    }

    func canComplete(_ task: LifeTask) -> Bool {
        !isCompletedForCurrentPeriod(task)
    }

    func isCompletedForCurrentPeriod(_ task: LifeTask) -> Bool {
        guard let completedAt = task.completedAt else { return false }
        let calendar = Calendar.current
        switch task.repeatRule {
        case .once:
            return true
        case .daily:
            return calendar.isDateInToday(completedAt)
        case .weekly:
            return calendar.isDate(completedAt, equalTo: Date(), toGranularity: .weekOfYear)
        }
    }

    func buyOrApply(_ item: ShopItem) {
        let owned = settings.ownedShopItemIDs.contains(item.id)
        if !owned {
            guard settings.energyBalance >= item.price else {
                storageErrorMessage = "Not enough Energy yet. Complete tasks to earn more."
                return
            }
            settings.energyBalance -= item.price
            settings.ownedShopItemIDs.insert(item.id)
        }

        switch item.kind {
        case .reservoirs: settings.appliedReservoirID = item.id
        case .spheres: settings.appliedSphereID = item.id
        case .sounds: settings.appliedSoundID = item.id
        }
        successMessage = owned ? "\(item.name) applied" : "\(item.name) purchased"
        save()
    }

    func energy(for category: LifeCategory, period: AnalyticsPeriod = .week) -> Int {
        records(in: period)
            .filter { $0.category == category }
            .reduce(0) { $0 + $1.weight.energy }
    }

    func records(in period: AnalyticsPeriod) -> [CompletionRecord] {
        let calendar = Calendar.current
        let start: Date
        switch period {
        case .day:
            start = calendar.startOfDay(for: Date())
        case .week:
            start = calendar.date(byAdding: .day, value: -6, to: calendar.startOfDay(for: Date())) ?? Date()
        case .month:
            start = calendar.date(byAdding: .month, value: -1, to: Date()) ?? Date()
        }
        return completionRecords.filter { $0.completedAt >= start }
    }

    func appliedItem(for kind: ShopKind) -> ShopItem {
        let id: String
        switch kind {
        case .reservoirs: id = settings.appliedReservoirID
        case .spheres: id = settings.appliedSphereID
        case .sounds: id = settings.appliedSoundID
        }
        if let item = shopItems.first(where: { $0.id == id }) {
            return item
        }
        if let fallback = shopItems.first(where: { $0.kind == kind }) {
            return fallback
        }
        return shopItems[0]
    }

    private func shiftedDeadline(from date: Date, rule: RepeatRule) -> Date? {
        switch rule {
        case .once:
            return nil
        case .daily:
            return Calendar.current.date(byAdding: .day, value: 1, to: date)
        case .weekly:
            return Calendar.current.date(byAdding: .day, value: 7, to: date)
        }
    }

    private func seedInitialTasks() {
        tasks = [
            .init(title: "Complete project presentation", category: .work, weight: .large, deadline: Calendar.current.date(byAdding: .day, value: 1, to: Date()), repeatRule: .once, note: "Prepare the final story and visuals."),
            .init(title: "Read 30 pages of book", category: .study, weight: .medium, deadline: Date(), repeatRule: .daily, note: ""),
            .init(title: "Morning meditation", category: .personal, weight: .small, deadline: Date(), repeatRule: .daily, note: ""),
            .init(title: "Call mom", category: .relationships, weight: .medium, deadline: Calendar.current.date(byAdding: .day, value: 3, to: Date()), repeatRule: .weekly, note: "")
        ]
    }
}

enum CompletionSoundPlayer {
    static func play(soundItemID: String) {
        let soundID: SystemSoundID
        switch soundItemID {
        case "flowing_water":
            soundID = 1103
        case "space_ambient":
            soundID = 1025
        case "crystal_chimes":
            soundID = 1057
        default:
            soundID = 1057
        }
        AudioServicesPlaySystemSound(soundID)
    }
}

enum AnalyticsPeriod: String, CaseIterable, Identifiable {
    case day
    case week
    case month

    var id: String { rawValue }

    var title: String {
        switch self {
        case .day: "Day"
        case .week: "Week"
        case .month: "Month"
        }
    }
}

extension JSONEncoder {
    static var appEncoder: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return encoder
    }
}

extension JSONDecoder {
    static var appDecoder: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}
