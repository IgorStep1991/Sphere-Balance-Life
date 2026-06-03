import SwiftUI
import UIKit

struct RootView: View {
    @EnvironmentObject private var store: AppStore

    var body: some View {
        Group {
            if store.settings.hasSeenOnboarding {
                MainTabView()
            } else {
                OnboardingView()
            }
        }
        .alert("Storage Notice", isPresented: Binding(
            get: { store.storageErrorMessage != nil },
            set: { if !$0 { store.storageErrorMessage = nil } }
        )) {
            Button("OK", role: .cancel) { store.storageErrorMessage = nil }
        } message: {
            Text(store.storageErrorMessage ?? "")
        }
        .overlay(alignment: .top) {
            if let message = store.successMessage {
                ToastView(message: message)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .task {
                        try? await Swift.Task.sleep(nanoseconds: 1_500_000_000)
                        await MainActor.run { store.successMessage = nil }
                    }
            }
        }
    }
}

struct MainTabView: View {
    var body: some View {
        TabView {
            HomeView()
                .tabItem { Label("Home", systemImage: "house") }
            TaskManagerView()
                .tabItem { Label("Tasks", systemImage: "checklist") }
            AnalyticsView()
                .tabItem { Label("Analytics", systemImage: "chart.bar") }
            ShopView()
                .tabItem { Label("Shop", systemImage: "bag") }
            ProfileView()
                .tabItem { Label("Profile", systemImage: "person") }
        }
        .tint(.cosmicPurple)
        .toolbarBackground(.black.opacity(0.88), for: .tabBar)
        .toolbarBackground(.visible, for: .tabBar)
    }
}

struct OnboardingView: View {
    @EnvironmentObject private var store: AppStore
    @State private var page = 0

    private let slides = [
        OnboardingSlide(assetName: "onboarding_balance_visual", symbol: "sparkles", title: "Balance Your Life Visually", subtitle: "Every completed task becomes energy that fills your life."),
        OnboardingSlide(assetName: "onboarding_dimensions_visual", symbol: "target", title: "Your Life Has Four Dimensions", subtitle: "Keep them balanced and watch your harmony grow."),
        OnboardingSlide(assetName: "onboarding_productivity_visual", symbol: "bolt", title: "Turn Productivity Into Progress", subtitle: "Every completed task fills your balance system."),
        OnboardingSlide(assetName: "onboarding_galaxy_visual", symbol: "paintpalette", title: "Create Your Personal Galaxy", subtitle: "Unlock designs and evolve your balance center.")
    ]

    var body: some View {
        ZStack {
            CosmicBackground()
            VStack(spacing: 28) {
                TabView(selection: $page) {
                    ForEach(slides.indices, id: \.self) { index in
                        OnboardingSlideView(slide: slides[index], page: index)
                            .tag(index)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))

                PageDots(count: slides.count, selected: page)

                HStack(spacing: 12) {
                    if page > 0 {
                        Button("Skip") { store.finishOnboarding() }
                            .buttonStyle(SecondaryCapsuleButtonStyle())
                            .accessibilityLabel("Skip onboarding")
                    }

                    Button(page == slides.count - 1 ? "Enter Sphere Balance Life" : "Next") {
                        if page == slides.count - 1 {
                            store.finishOnboarding()
                        } else {
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { page += 1 }
                        }
                    }
                    .buttonStyle(PrimaryCapsuleButtonStyle())
                    .accessibilityLabel(page == slides.count - 1 ? "Enter Sphere Balance Life" : "Next onboarding page")
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 28)
            }
        }
    }
}

struct OnboardingSlide {
    var assetName: String
    var symbol: String
    var title: String
    var subtitle: String
}

struct OnboardingSlideView: View {
    var slide: OnboardingSlide
    var page: Int

    var body: some View {
        VStack(spacing: 28) {
            Spacer(minLength: 64)
            ZStack {
                AssetSlotView(name: slide.assetName, mode: .contain)
                    .frame(width: 220, height: 220)
                    .opacity(0.18)
                OnboardingGraphic(page: page)
            }
            .frame(height: 270)

            Image(systemName: slide.symbol)
                .font(.system(size: 42, weight: .semibold))
                .foregroundStyle(Color.cosmicPurple)

            VStack(spacing: 14) {
                Text(slide.title)
                    .font(.system(.largeTitle, design: .rounded, weight: .bold))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.white)
                    .minimumScaleFactor(0.75)
                Text(slide.subtitle)
                    .font(.title3)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.white.opacity(0.68))
                    .lineSpacing(4)
            }
            .padding(.horizontal, 32)
            Spacer()
        }
    }
}

struct HomeView: View {
    @EnvironmentObject private var store: AppStore
    @State private var showingCreate = false

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                CosmicBackground()
                ScrollView {
                    VStack(spacing: 24) {
                        HeaderView(title: "Energy Center", subtitle: "Your cosmic energy spheres")

                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 26) {
                            ForEach(LifeCategory.allCases) { category in
                                EnergyReservoirCard(category: category, energy: store.energy(for: category, period: .day))
                            }
                        }
                        .padding(.horizontal, 32)

                        if let imbalance = imbalanceMessage {
                            NoticeView(title: "Balance signal", message: imbalance, systemImage: "exclamationmark.triangle.fill")
                                .padding(.horizontal, 32)
                        }

                        Spacer(minLength: 110)
                    }
                    .padding(.top, 34)
                }

                Button {
                    showingCreate = true
                } label: {
                    Label("Quick Task", systemImage: "plus")
                }
                .buttonStyle(PrimaryCapsuleButtonStyle())
                .padding(.horizontal, 56)
                .padding(.bottom, 16)
                .accessibilityLabel("Create quick task")
            }
            .sheet(isPresented: $showingCreate) {
                TaskFormView(mode: .create)
                    .presentationDetents([.large])
                    .presentationDragIndicator(.visible)
            }
        }
    }

    private var imbalanceMessage: String? {
        let values = LifeCategory.allCases.map { ($0, store.energy(for: $0, period: .day)) }
        guard let strongest = values.max(by: { $0.1 < $1.1 }), strongest.1 >= 80 else { return nil }
        let weak = values.filter { $0.1 <= 20 && $0.0 != strongest.0 }.map { $0.0.title }
        guard !weak.isEmpty else { return nil }
        return "\(strongest.0.title) is leading today. \(weak.joined(separator: " and ")) could use attention."
    }
}

struct TaskManagerView: View {
    @EnvironmentObject private var store: AppStore
    @State private var selectedFilter: TaskFilter = .active
    @State private var selectedCategory: LifeCategory = .work
    @State private var showingCreate = false

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                CosmicBackground()
                ScrollView {
                    VStack(spacing: 22) {
                        HeaderView(title: "Task Manager", subtitle: "Complete tasks to generate energy")
                        SegmentedPicker(selection: $selectedFilter, items: TaskFilter.allCases, title: \.title)
                            .padding(.horizontal, 32)
                        CategoryPicker(selection: $selectedCategory)
                            .padding(.horizontal, 32)

                        let tasks = filteredTasks
                        if tasks.isEmpty {
                            EmptyTasksView(category: selectedCategory)
                                .padding(.horizontal, 32)
                                .padding(.top, 4)
                        } else {
                            LazyVStack(spacing: 14) {
                                ForEach(tasks) { task in
                                    TaskCardView(task: task) {
                                        TaskDetailsView(taskID: task.id)
                                    }
                                    .swipeActions(edge: .leading, allowsFullSwipe: true) {
                                        Button {
                                            store.completeTask(task)
                                        } label: {
                                            Label("Complete", systemImage: "checkmark")
                                        }
                                        .disabled(!store.canComplete(task))
                                        .tint(.mint)
                                    }
                                    .swipeActions(edge: .trailing) {
                                        Button(role: .destructive) {
                                            store.deleteTask(task)
                                        } label: {
                                            Label("Delete", systemImage: "trash")
                                        }
                                    }
                                }
                            }
                            .padding(.horizontal, 32)
                        }
                        Spacer(minLength: 140)
                    }
                    .padding(.top, 34)
                }

                Button {
                    showingCreate = true
                } label: {
                    Label("Create New Task", systemImage: "plus")
                }
                .buttonStyle(PrimaryCapsuleButtonStyle())
                .padding(.horizontal, 56)
                .padding(.bottom, 16)
            }
            .sheet(isPresented: $showingCreate) {
                TaskFormView(mode: .create, initialCategory: selectedCategory)
                    .presentationDetents([.large])
                    .presentationDragIndicator(.visible)
            }
        }
    }

    private var filteredTasks: [LifeTask] {
        store.tasks.filter { task in
            guard task.category == selectedCategory else { return false }
            switch selectedFilter {
            case .active:
                return true
            case .today:
                guard let deadline = task.deadline else { return false }
                return Calendar.current.isDateInToday(deadline)
            case .upcoming:
                guard let deadline = task.deadline else { return false }
                return deadline > Date() && !Calendar.current.isDateInToday(deadline)
            case .repeating:
                return task.repeatRule != .once
            }
        }
    }
}

enum TaskFormMode {
    case create
    case edit(LifeTask)
}

struct TaskFormView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    var mode: TaskFormMode

    @State private var title: String
    @State private var category: LifeCategory
    @State private var weight: EnergyWeight
    @State private var hasDeadline: Bool
    @State private var deadline: Date
    @State private var repeatRule: RepeatRule
    @State private var note: String
    @State private var validationMessage: String?
    @FocusState private var focusedField: Field?

    enum Field {
        case title
        case note
    }

    init(mode: TaskFormMode, initialCategory: LifeCategory = .work) {
        self.mode = mode
        switch mode {
        case .create:
            _title = State(initialValue: "")
            _category = State(initialValue: initialCategory)
            _weight = State(initialValue: .medium)
            _hasDeadline = State(initialValue: false)
            _deadline = State(initialValue: Date())
            _repeatRule = State(initialValue: .once)
            _note = State(initialValue: "")
        case .edit(let task):
            _title = State(initialValue: task.title)
            _category = State(initialValue: task.category)
            _weight = State(initialValue: task.weight)
            _hasDeadline = State(initialValue: task.deadline != nil)
            _deadline = State(initialValue: task.deadline ?? Date())
            _repeatRule = State(initialValue: task.repeatRule)
            _note = State(initialValue: task.note)
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                CosmicBackground()
                ScrollView {
                    VStack(alignment: .leading, spacing: 22) {
                        Text(formTitle)
                            .font(.system(.largeTitle, design: .rounded, weight: .bold))
                            .foregroundStyle(.white)

                        VStack(alignment: .leading, spacing: 8) {
                            FieldLabel("Task Name")
                            TextField("Enter task name...", text: $title)
                                .focused($focusedField, equals: .title)
                                .textInputAutocapitalization(.sentences)
                                .submitLabel(.done)
                                .onChange(of: title) { _, newValue in
                                    if newValue.count > 60 { title = String(newValue.prefix(60)) }
                                }
                                .styledInput()
                        }

                        VStack(alignment: .leading, spacing: 12) {
                            FieldLabel("Category")
                            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 14) {
                                ForEach(LifeCategory.allCases) { item in
                                    ChoiceButton(isSelected: category == item, color: item.color) {
                                        category = item
                                    } label: {
                                        Label(item.title, systemImage: item.icon)
                                    }
                                }
                            }
                        }

                        VStack(alignment: .leading, spacing: 12) {
                            FieldLabel("Energy Weight")
                            ForEach(EnergyWeight.allCases) { item in
                                ChoiceButton(isSelected: weight == item, color: category.color) {
                                    weight = item
                                } label: {
                                    HStack(spacing: 14) {
                                        EnergyDots(count: item.rawValue, color: category.color)
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(item.title).font(.headline)
                                            Text(item.subtitle).font(.subheadline).foregroundStyle(.white.opacity(0.56))
                                        }
                                        Spacer()
                                    }
                                }
                            }
                        }

                        Toggle("Deadline", isOn: $hasDeadline)
                            .tint(.cosmicPurple)
                            .foregroundStyle(.white)
                        if hasDeadline {
                            DatePicker("Date and time", selection: $deadline, displayedComponents: [.date, .hourAndMinute])
                                .datePickerStyle(.compact)
                                .foregroundStyle(.white)
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            FieldLabel("Repeat")
                            Picker("Repeat", selection: $repeatRule) {
                                ForEach(RepeatRule.allCases) { rule in
                                    Text(rule.title).tag(rule)
                                }
                            }
                            .pickerStyle(.segmented)
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            FieldLabel("Notes (Optional)")
                            TextEditor(text: $note)
                                .focused($focusedField, equals: .note)
                                .frame(minHeight: 92)
                                .scrollContentBackground(.hidden)
                                .padding(10)
                                .background(.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 18))
                                .overlay(RoundedRectangle(cornerRadius: 18).stroke(.white.opacity(0.10)))
                                .foregroundStyle(.white)
                                .onChange(of: note) { _, newValue in
                                    if newValue.count > 140 { note = String(newValue.prefix(140)) }
                                }
                        }

                        if let validationMessage {
                            Label(validationMessage, systemImage: "exclamationmark.circle.fill")
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(.pink)
                        }

                        Button("Save Task") { save() }
                            .buttonStyle(PrimaryCapsuleButtonStyle())
                            .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                            .opacity(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.55 : 1)
                    }
                    .padding(24)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                    }
                    .accessibilityLabel("Close task form")
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { focusedField = nil }
                }
            }
        }
    }

    private var formTitle: String {
        switch mode {
        case .create: "Create Task"
        case .edit: "Edit Task"
        }
    }

    private func save() {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            validationMessage = "Add a clear task name."
            return
        }
        guard trimmed.count <= 60 else {
            validationMessage = "Task name can be up to 60 characters."
            return
        }

        let deadlineValue = hasDeadline ? deadline : nil
        switch mode {
        case .create:
            store.addTask(.init(title: trimmed, category: category, weight: weight, deadline: deadlineValue, repeatRule: repeatRule, note: note.trimmingCharacters(in: .whitespacesAndNewlines)))
        case .edit(let existing):
            var updated = existing
            updated.title = trimmed
            updated.category = category
            updated.weight = weight
            updated.deadline = deadlineValue
            updated.repeatRule = repeatRule
            updated.note = note.trimmingCharacters(in: .whitespacesAndNewlines)
            store.updateTask(updated)
        }
        dismiss()
    }
}

struct TaskDetailsView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    let taskID: UUID
    @State private var showingEdit = false
    @State private var showingDelete = false

    private var task: LifeTask? {
        store.tasks.first { $0.id == taskID }
    }

    var body: some View {
        ZStack {
            CosmicBackground()
            if let task {
                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        HeaderView(title: "Task Details", subtitle: nil)
                        VStack(alignment: .leading, spacing: 22) {
                            HStack(alignment: .top, spacing: 18) {
                                CategoryIcon(category: task.category, size: 64)
                                VStack(alignment: .leading, spacing: 10) {
	                                    Text(task.title)
	                                        .font(.system(.title, design: .rounded, weight: .bold))
	                                        .foregroundStyle(.white)
                                            .lineLimit(2)
                                            .minimumScaleFactor(0.72)
                                            .fixedSize(horizontal: false, vertical: true)
                                    Text(task.category.title)
                                        .font(.caption.weight(.bold))
                                        .foregroundStyle(task.category.color)
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 6)
                                        .background(task.category.color.opacity(0.16), in: Capsule())
                                }
                            }
                            DetailRow(icon: "circle.grid.3x3.fill", label: "Energy Weight", value: task.weight.title, color: task.category.color)
                            DetailRow(icon: "calendar", label: "Deadline", value: task.deadline?.formatted(date: .abbreviated, time: .omitted) ?? "No deadline", color: .white.opacity(0.7))
                            DetailRow(icon: "repeat", label: "Repeat", value: task.repeatRule.title, color: .white.opacity(0.7))
                            DetailRow(icon: "clock", label: "Created", value: task.createdAt.formatted(date: .abbreviated, time: .omitted), color: .white.opacity(0.7))
                            if !task.note.isEmpty {
                                DetailRow(icon: "note.text", label: "Note", value: task.note, color: .white.opacity(0.7))
                            }
	                        }
	                        .padding(24)
	                        .cosmicCard()
                            .frame(maxWidth: .infinity, alignment: .leading)

                        Button {
                            showingEdit = true
                        } label: {
                            Label("Edit Task", systemImage: "square.and.pencil")
                        }
                        .buttonStyle(PrimaryCapsuleButtonStyle())

                        Button {
                            store.completeTask(task)
                            dismiss()
                        } label: {
                            Label("Mark Complete", systemImage: "checkmark")
                        }
                        .buttonStyle(SolidCapsuleButtonStyle(color: .mint))
                        .disabled(!store.canComplete(task))
                        .opacity(store.canComplete(task) ? 1 : 0.55)

                        Button(role: .destructive) {
                            showingDelete = true
                        } label: {
                            Label("Delete Task", systemImage: "trash")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                        .tint(.white.opacity(0.75))
                        .controlSize(.large)

                        VStack(alignment: .leading, spacing: 14) {
                            Text("Activity History")
                                .font(.headline)
                                .foregroundStyle(.white)
                            Label("Created \(task.createdAt.formatted(date: .abbreviated, time: .shortened))", systemImage: "circle.fill")
                                .font(.subheadline)
                                .foregroundStyle(.white.opacity(0.68))
                        }
                        .padding(24)
                        .cosmicCard()
	                    }
	                    .padding(.horizontal, 24)
                    .padding(.top, 34)
                    .padding(.bottom, 48)
                }
            } else {
                ContentUnavailableView("Task no longer exists", systemImage: "tray", description: Text("It may have been deleted on another screen."))
            }
        }
        .sheet(isPresented: $showingEdit) {
            if let task {
                TaskFormView(mode: .edit(task))
            }
        }
        .confirmationDialog("Delete this task?", isPresented: $showingDelete, titleVisibility: .visible) {
            Button("Delete Task", role: .destructive) {
                if let task {
                    store.deleteTask(task)
                    dismiss()
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This removes the task from your active list.")
        }
    }
}

struct AnalyticsView: View {
    @EnvironmentObject private var store: AppStore
    @State private var period: AnalyticsPeriod = .week

    var body: some View {
        ZStack {
            CosmicBackground()
            ScrollView {
                VStack(spacing: 24) {
                    HeaderView(title: "Balance Hall", subtitle: "Your cosmic analytics dashboard")
                    SegmentedPicker(selection: $period, items: AnalyticsPeriod.allCases, title: \.title)
                        .padding(.horizontal, 32)

                    RadarCard(period: period)
                        .padding(.horizontal, 32)

                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 14) {
                        MetricCard(icon: "chart.line.uptrend.xyaxis", color: .cosmicPurple, title: "Total Energy", value: "\(totalEnergy)", subtitle: "generated")
                        MetricCard(icon: "rosette", color: .mint, title: "Strongest", value: strongest.title, subtitle: "\(store.energy(for: strongest, period: period)) energy")
                        MetricCard(icon: "exclamationmark.circle", color: .pink, title: "Needs Attention", value: weakest.title, subtitle: "\(store.energy(for: weakest, period: period)) energy")
                        MetricCard(icon: "chart.bar.fill", color: .orange, title: "Weekly Growth", value: "+\(weeklyGrowth)", subtitle: "vs last week")
                    }
                    .padding(.horizontal, 32)

                    FlowTimelineCard(period: period)
                        .padding(.horizontal, 32)
                }
                .padding(.top, 34)
                .padding(.bottom, 48)
            }
        }
    }

    private var totalEnergy: Int {
        LifeCategory.allCases.reduce(0) { $0 + store.energy(for: $1, period: period) }
    }

    private var strongest: LifeCategory {
        LifeCategory.allCases.max { store.energy(for: $0, period: period) < store.energy(for: $1, period: period) } ?? .work
    }

    private var weakest: LifeCategory {
        LifeCategory.allCases.min { store.energy(for: $0, period: period) < store.energy(for: $1, period: period) } ?? .relationships
    }

    private var weeklyGrowth: Int {
        store.records(in: .week).reduce(0) { $0 + $1.weight.energy }
    }
}

struct ShopView: View {
    @EnvironmentObject private var store: AppStore
    @State private var kind: ShopKind = .reservoirs

    var body: some View {
        ZStack {
            CosmicBackground()
            ScrollView {
                VStack(spacing: 24) {
                    HeaderView(title: "Design Shop", subtitle: "Customize your cosmic experience")
                    HStack {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Energy Balance")
                                .font(.subheadline)
                                .foregroundStyle(.white.opacity(0.6))
                            Text("\(store.settings.energyBalance)")
                                .font(.system(.largeTitle, design: .rounded, weight: .bold))
                                .foregroundStyle(.white)
                        }
                        Spacer()
                        Image(systemName: "sparkles")
                            .font(.title2.weight(.bold))
                            .foregroundStyle(.white)
                            .frame(width: 58, height: 58)
                            .background(Color.cosmicPurple, in: RoundedRectangle(cornerRadius: 18))
                    }
                    .padding(20)
                    .cosmicCard()
                    .padding(.horizontal, 32)

                    SegmentedPicker(selection: $kind, items: ShopKind.allCases, title: \.title)
                        .padding(.horizontal, 32)

                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                        ForEach(store.shopItems.filter { $0.kind == kind }) { item in
                            ShopItemCard(item: item)
                        }
                    }
                    .padding(.horizontal, 32)
                }
                .padding(.top, 34)
                .padding(.bottom, 48)
            }
        }
    }
}

struct ProfileView: View {
    @EnvironmentObject private var store: AppStore

    var body: some View {
        ZStack {
            CosmicBackground()
            ScrollView {
                VStack(spacing: 24) {
                    VStack(spacing: 12) {
                        AssetSlotView(name: "profile_avatar_placeholder", mode: .contain)
                            .frame(width: 98, height: 98)
                            .clipShape(RoundedRectangle(cornerRadius: 26))
                        Text("Sphere Master")
                            .font(.system(.largeTitle, design: .rounded, weight: .bold))
                            .foregroundStyle(.white)
                        Text("Balance Champion")
                            .foregroundStyle(.white.opacity(0.58))
                    }
                    .padding(.top, 44)

                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 14) {
                        MetricCard(icon: "target", color: .cosmicPurple, title: "", value: "\(store.completionRecords.count)", subtitle: "Tasks Completed")
                        MetricCard(icon: "bolt", color: .orange, title: "", value: "\(store.completionRecords.reduce(0) { $0 + $1.weight.energy })", subtitle: "Energy Generated")
                        MetricCard(icon: "chart.line.uptrend.xyaxis", color: .mint, title: "", value: "\(longestStreak)", subtitle: "Longest Streak")
                        MetricCard(icon: "scope", color: .pink, title: "", value: "\(balanceScore)%", subtitle: "Balance Score")
                    }
                    .padding(.horizontal, 32)

                    VStack(alignment: .leading, spacing: 22) {
                        Label("Settings", systemImage: "gearshape")
                            .font(.title3.weight(.bold))
                            .foregroundStyle(.white)
                        SettingToggle(title: "Notifications", subtitle: "Get task reminders", systemImage: "bell", isOn: $store.settings.notificationsEnabled)
                        SettingToggle(title: "Sounds", subtitle: "Crystal Chimes", systemImage: "moon", isOn: $store.settings.soundsEnabled)
                        SettingToggle(title: "Data Backup", subtitle: "Local backup enabled", systemImage: "externaldrive", isOn: $store.settings.backupEnabled)
                    }
                    .padding(24)
                    .cosmicCard()
                    .padding(.horizontal, 32)
                    .onChange(of: store.settings) { _, _ in store.save() }
                }
                .padding(.bottom, 48)
            }
        }
    }

    private var longestStreak: Int {
        let days = Set(store.completionRecords.map { Calendar.current.startOfDay(for: $0.completedAt) })
        return min(days.count, max(days.count, 1))
    }

    private var balanceScore: Int {
        let values = LifeCategory.allCases.map { store.energy(for: $0, period: .week) }
        guard let maxEnergy = values.max(), maxEnergy > 0 else { return 0 }
        let average = Double(values.reduce(0, +)) / Double(values.count)
        let variance = values.reduce(0.0) { $0 + abs(Double($1) - average) }
        return Int(Swift.max(0, 100 - variance / Double(maxEnergy) * 25))
    }
}

enum AssetScaleMode {
    case cover
    case contain
    case fill
}

struct AssetSlotView: View {
    var name: String
    var mode: AssetScaleMode

    var body: some View {
        Group {
            if let image = UIImage(named: name) {
                Image(uiImage: image)
                    .resizable()
                    .modifier(AssetScaleModifier(mode: mode))
            } else {
                ZStack {
                    RoundedRectangle(cornerRadius: 18)
                        .fill(.white.opacity(0.08))
                    RoundedRectangle(cornerRadius: 18)
                        .stroke(style: StrokeStyle(lineWidth: 1, dash: [5, 5]))
                        .foregroundStyle(.white.opacity(0.32))
                    VStack(spacing: 6) {
                        Image(systemName: "photo")
                            .font(.title3)
                        Text(name)
                            .font(.caption2.weight(.semibold))
                            .multilineTextAlignment(.center)
                            .lineLimit(3)
                            .minimumScaleFactor(0.55)
                    }
                    .foregroundStyle(.white.opacity(0.62))
                    .padding(8)
                }
            }
        }
        .clipped()
    }
}

struct AssetScaleModifier: ViewModifier {
    var mode: AssetScaleMode

    func body(content: Content) -> some View {
        switch mode {
        case .cover:
            content.scaledToFill()
        case .contain:
            content.scaledToFit()
        case .fill:
            content
        }
    }
}

struct CosmicBackground: View {
    var body: some View {
        ZStack {
            LinearGradient(colors: [.black, Color(red: 0.07, green: 0.01, blue: 0.13), .black], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
            AssetSlotView(name: "cosmic_background", mode: .cover)
                .opacity(0.08)
                .ignoresSafeArea()
            StarField()
                .ignoresSafeArea()
        }
    }
}

struct StarField: View {
    private let points: [CGPoint] = [
        .init(x: 0.12, y: 0.08), .init(x: 0.76, y: 0.05), .init(x: 0.52, y: 0.18),
        .init(x: 0.18, y: 0.36), .init(x: 0.68, y: 0.44), .init(x: 0.95, y: 0.32),
        .init(x: 0.28, y: 0.62), .init(x: 0.55, y: 0.72), .init(x: 0.84, y: 0.86)
    ]

    var body: some View {
        GeometryReader { proxy in
            ForEach(points.indices, id: \.self) { index in
                Circle()
                    .fill(.white.opacity(index.isMultiple(of: 2) ? 0.65 : 0.35))
                    .frame(width: index.isMultiple(of: 3) ? 4 : 3, height: index.isMultiple(of: 3) ? 4 : 3)
                    .position(x: proxy.size.width * points[index].x, y: proxy.size.height * points[index].y)
            }
        }
    }
}

struct HeaderView: View {
    var title: String
    var subtitle: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(.largeTitle, design: .rounded, weight: .bold))
                .foregroundStyle(.white)
                .minimumScaleFactor(0.72)
            if let subtitle {
                Text(subtitle)
                    .font(.body)
                    .foregroundStyle(.white.opacity(0.62))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 32)
    }
}

struct EnergyReservoirCard: View {
    @EnvironmentObject private var store: AppStore
    var category: LifeCategory
    var energy: Int
    @State private var isFloating = false

    private var sphereCount: Int { max(0, min(5, energy / 10)) }
    private var appliedSphere: ShopItem { store.appliedItem(for: .spheres) }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center, spacing: 8) {
                Text(category.symbolText)
                    .font(.title3)
                VStack(alignment: .leading, spacing: 2) {
                    Text(category.title)
                        .font(.headline.weight(.bold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.72)
                    Text("\(energy) energy")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.62))
                        .lineLimit(1)
                        .minimumScaleFactor(0.72)
                }
            }
            ZStack {
                Circle()
                    .fill(category.color.opacity(0.16))
                    .overlay(Circle().stroke(category.color.opacity(0.58), lineWidth: 1.4))
                    .shadow(color: category.color.opacity(0.28), radius: 18)
                ForEach(0..<sphereCount, id: \.self) { index in
                    FloatingEnergySphere(
                        index: index,
                        color: category.color,
                        gradient: sphereGradient,
                        size: sphereSize(for: index),
                        isFloating: isFloating
                    )
                }
                if sphereCount == 0 {
                    Text("0\nspheres")
                        .font(.caption.weight(.semibold))
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.white.opacity(0.42))
                } else {
                    Text("\(sphereCount)\nspheres")
                        .font(.title3.weight(.bold))
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.white)
                }
            }
            .aspectRatio(1, contentMode: .fit)
            .frame(maxWidth: .infinity)
            .onAppear {
                withAnimation(.easeInOut(duration: 2.8).repeatForever(autoreverses: true)) {
                    isFloating = true
                }
            }
            .accessibilityLabel("\(category.title), \(energy) energy, \(sphereCount) spheres")
        }
        .foregroundStyle(.white)
        .padding(16)
        .cosmicCard()
    }

    private var sphereGradient: LinearGradient {
        let tint = Color(hex: appliedSphere.tintHex)
        return LinearGradient(colors: [category.color, tint.opacity(0.85)], startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    private func sphereSize(for index: Int) -> CGFloat {
        switch appliedSphere.id {
        case "stardust": 8
        case "water_droplets": 26
        case "nebula_orbs": 34
        default: index.isMultiple(of: 2) ? 30 : 24
        }
    }
}

struct FloatingEnergySphere: View {
    var index: Int
    var color: Color
    var gradient: LinearGradient
    var size: CGFloat
    var isFloating: Bool

    var body: some View {
        Circle()
            .fill(gradient)
            .frame(width: size, height: size)
            .shadow(color: color.opacity(0.75), radius: 12)
            .offset(x: baseX + (isFloating ? driftX : -driftX), y: baseY + (isFloating ? driftY : -driftY))
            .animation(.easeInOut(duration: duration).repeatForever(autoreverses: true).delay(delay), value: isFloating)
    }

    private var baseX: CGFloat { CGFloat((index % 3) - 1) * 24 }
    private var baseY: CGFloat { CGFloat(index / 3) * -20 + 28 }
    private var driftX: CGFloat { CGFloat(index.isMultiple(of: 2) ? 9 : -7) }
    private var driftY: CGFloat { CGFloat(index.isMultiple(of: 3) ? -8 : 7) }
    private var delay: Double { Double(index) * 0.18 }
    private var duration: Double { 2.2 + Double(index % 3) * 0.35 }
}

struct TaskCardView<Destination: View>: View {
    @EnvironmentObject private var store: AppStore
    var task: LifeTask
    @ViewBuilder var destination: () -> Destination

    var body: some View {
        let isCompletedForPeriod = store.isCompletedForCurrentPeriod(task)

        HStack(alignment: .top, spacing: 16) {
            Button {
                store.completeTask(task)
            } label: {
                Circle()
                    .fill(isCompletedForPeriod ? task.category.color.opacity(0.22) : .clear)
                    .stroke(task.category.color, lineWidth: 2)
                    .frame(width: 42, height: 42)
                    .overlay {
                        if isCompletedForPeriod {
                            Image(systemName: "checkmark")
                                .font(.headline.weight(.bold))
                                .foregroundStyle(task.category.color)
                        }
                    }
            }
            .buttonStyle(.plain)
            .disabled(!store.canComplete(task))
            .contentShape(Circle())
            .accessibilityLabel(isCompletedForPeriod ? "\(task.title) completed for this period" : "Complete \(task.title)")

            NavigationLink {
                destination()
            } label: {
                VStack(alignment: .leading, spacing: 10) {
                    Text(task.title)
                        .font(.headline.weight(.bold))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.leading)

                    VStack(alignment: .leading, spacing: 7) {
                        Text(task.weight.title)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.white.opacity(0.72))
                            .lineLimit(1)
                            .minimumScaleFactor(0.72)

                        EnergyDots(count: task.weight.rawValue, color: task.category.color)

                        if let deadline = task.deadline {
                            Label(deadline.formatted(date: .numeric, time: .omitted), systemImage: "calendar")
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.58))
                                .lineLimit(1)
                        }

                        if task.repeatRule != .once {
                            Text(task.repeatRule.title.lowercased())
                                .font(.caption2.weight(.bold))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(task.category.color.opacity(0.28), in: Capsule())
                                .foregroundStyle(task.category.color)
                                .lineLimit(1)
                        }

                        if isCompletedForPeriod, let completedAt = task.lastCompletedAt {
                            Label("Completed \(completedAt.formatted(date: .omitted, time: .shortened))", systemImage: "checkmark.circle.fill")
                                .font(.caption2)
                                .foregroundStyle(task.category.color.opacity(0.9))
                                .lineLimit(1)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(.plain)
            Spacer()
            Button {
                store.deleteTask(task)
            } label: {
                Image(systemName: "trash")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.68))
                    .frame(width: 42, height: 42)
                    .background(.white.opacity(0.08), in: Circle())
            }
            .accessibilityLabel("Delete \(task.title)")
        }
        .padding(20)
        .cosmicCard()
    }
}

struct EmptyTasksView: View {
    var category: LifeCategory

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: category.icon)
                .font(.system(size: 46, weight: .semibold))
                .foregroundStyle(category.color)
                .frame(width: 72, height: 72)
                .background(category.color.opacity(0.14), in: Circle())
            Text("No tasks in \(category.title)")
                .font(.headline)
                .foregroundStyle(.white.opacity(0.72))
            EnergyDots(count: 5, color: category.color)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 34)
        .cosmicCard()
    }
}

struct AnalyticsRadarShape: Shape {
    var values: [Double]

    func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let radius = min(rect.width, rect.height) * 0.38
        var path = Path()
        for index in 0..<values.count {
            let angle = -CGFloat.pi / 2 + CGFloat(index) * 2 * .pi / CGFloat(values.count)
            let point = CGPoint(x: center.x + cos(angle) * radius * values[index], y: center.y + sin(angle) * radius * values[index])
            index == 0 ? path.move(to: point) : path.addLine(to: point)
        }
        path.closeSubpath()
        return path
    }
}

struct RadarCard: View {
    @EnvironmentObject private var store: AppStore
    var period: AnalyticsPeriod

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Life Balance Radar")
                .font(.headline)
                .foregroundStyle(.white)
            ZStack {
                RadarGrid()
                AnalyticsRadarShape(values: values)
                    .fill(Color.cosmicPurple.opacity(0.45))
                AnalyticsRadarShape(values: values)
                    .stroke(Color.cosmicPurple, lineWidth: 2)
                ForEach(Array(LifeCategory.allCases.enumerated()), id: \.element.id) { index, category in
                    Text(category.title)
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.58))
                        .position(labelPosition(index: index))
                }
            }
            .frame(height: 280)
        }
        .padding(24)
        .cosmicCard()
    }

    private var values: [Double] {
        let raw = LifeCategory.allCases.map { store.energy(for: $0, period: period) }
        let maxValue = max(raw.max() ?? 1, 1)
        return raw.map { max(0.12, Double($0) / Double(maxValue)) }
    }

    private func labelPosition(index: Int) -> CGPoint {
        switch index {
        case 0: CGPoint(x: 142, y: 16)
        case 1: CGPoint(x: 262, y: 140)
        case 2: CGPoint(x: 142, y: 260)
        default: CGPoint(x: 24, y: 140)
        }
    }
}

struct RadarGrid: View {
    var body: some View {
        GeometryReader { proxy in
            let rect = proxy.frame(in: .local)
            let center = CGPoint(x: rect.midX, y: rect.midY)
            let radius = min(rect.width, rect.height) * 0.38
            Path { path in
                for step in 1...4 {
                    let current = radius * CGFloat(step) / 4
                    let points = (0..<4).map { index in
                        let angle = -CGFloat.pi / 2 + CGFloat(index) * .pi / 2
                        return CGPoint(x: center.x + cos(angle) * current, y: center.y + sin(angle) * current)
                    }
                    path.move(to: points[0])
                    points.dropFirst().forEach { path.addLine(to: $0) }
                    path.closeSubpath()
                }
                for index in 0..<4 {
                    let angle = -CGFloat.pi / 2 + CGFloat(index) * .pi / 2
                    path.move(to: center)
                    path.addLine(to: CGPoint(x: center.x + cos(angle) * radius, y: center.y + sin(angle) * radius))
                }
            }
            .stroke(.white.opacity(0.13), lineWidth: 1)
        }
    }
}

struct FlowTimelineCard: View {
    @EnvironmentObject private var store: AppStore
    var period: AnalyticsPeriod

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Energy Flow Timeline")
                .font(.headline)
                .foregroundStyle(.white)
            GeometryReader { proxy in
                let records = store.records(in: period)
                let totals = dailyTotals(records: records)
                let maxValue = max(totals.max() ?? 1, 1)
                Path { path in
                    for index in totals.indices {
                        let x = proxy.size.width * CGFloat(index) / CGFloat(max(totals.count - 1, 1))
                        let y = proxy.size.height - proxy.size.height * CGFloat(totals[index]) / CGFloat(maxValue)
                        index == 0 ? path.move(to: CGPoint(x: x, y: y)) : path.addLine(to: CGPoint(x: x, y: y))
                    }
                }
                .stroke(Color.cosmicBlue, lineWidth: 3)
                .shadow(color: Color.cosmicBlue.opacity(0.6), radius: 8)
            }
            .frame(height: 150)
            HStack {
                ForEach(LifeCategory.allCases) { category in
                    Label(category.title, systemImage: "circle.fill")
                        .font(.caption2)
                        .foregroundStyle(category.color)
                }
            }
        }
        .padding(24)
        .cosmicCard()
    }

    private func dailyTotals(records: [CompletionRecord]) -> [Int] {
        let calendar = Calendar.current
        return (0..<7).map { offset in
            let day = calendar.date(byAdding: .day, value: offset - 6, to: Date()) ?? Date()
            return records.filter { calendar.isDate($0.completedAt, inSameDayAs: day) }.reduce(0) { $0 + $1.weight.energy }
        }
    }
}

struct ShopItemCard: View {
    @EnvironmentObject private var store: AppStore
    var item: ShopItem

    private var isOwned: Bool { store.settings.ownedShopItemIDs.contains(item.id) }
    private var isApplied: Bool {
        switch item.kind {
        case .reservoirs: store.settings.appliedReservoirID == item.id
        case .spheres: store.settings.appliedSphereID == item.id
        case .sounds: store.settings.appliedSoundID == item.id
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            ShopPreview(kind: item.kind, tint: Color(hex: item.tintHex), itemID: item.id)
                .frame(maxWidth: .infinity, minHeight: 120, alignment: .center)
            Text(item.name)
                .font(.headline.weight(.bold))
                .foregroundStyle(.white)
                .lineLimit(2)
                .minimumScaleFactor(0.75)
            Button {
                store.buyOrApply(item)
            } label: {
                Label(buttonTitle, systemImage: isOwned ? "checkmark" : "sparkles")
                    .font(.subheadline.weight(.bold))
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(SolidCapsuleButtonStyle(color: isApplied ? .mint.opacity(0.72) : .cosmicPurple))
        }
        .padding(16)
        .cosmicCard(border: isApplied ? Color(hex: item.tintHex) : .cosmicPurple.opacity(0.28))
        .accessibilityElement(children: .combine)
    }

    private var buttonTitle: String {
        if isApplied { "Applied" }
        else if isOwned { "Owned" }
        else { "\(item.price) Energy" }
    }
}

struct ShopPreview: View {
    var kind: ShopKind
    var tint: Color
    var itemID: String

    var body: some View {
        ZStack {
            switch kind {
            case .reservoirs:
                RoundedRectangle(cornerRadius: itemID == "neon_tubes" ? 12 : 28)
                    .fill(LinearGradient(colors: [tint.opacity(0.55), tint.opacity(0.16)], startPoint: .top, endPoint: .bottom))
                    .frame(width: 84, height: 70)
                    .shadow(color: tint.opacity(0.8), radius: 14)
            case .spheres:
                HStack(spacing: 12) {
                    ForEach(0..<3, id: \.self) { _ in
                        Circle()
                            .fill(tint)
                            .frame(width: itemID == "stardust" ? 9 : 34, height: itemID == "stardust" ? 9 : 34)
                            .shadow(color: tint.opacity(0.8), radius: 12)
                    }
                }
            case .sounds:
                Text(soundIcon)
                    .font(.system(size: 42))
            }
        }
        .frame(maxWidth: .infinity, minHeight: 120, alignment: .center)
    }

    private var soundIcon: String {
        switch itemID {
        case "flowing_water": "💧"
        case "space_ambient": "🌌"
        default: "🔔"
        }
    }
}

struct MetricCard: View {
    var icon: String
    var color: Color
    var title: String
    var value: String
    var subtitle: String

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Image(systemName: icon)
                .font(.headline)
                .foregroundStyle(.white)
                .frame(width: 42, height: 42)
                .background(color, in: RoundedRectangle(cornerRadius: 14))
            if !title.isEmpty {
                Text(title)
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.58))
            }
            Text(value)
                .font(.system(.title, design: .rounded, weight: .bold))
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(subtitle)
                .font(.caption)
                .foregroundStyle(.white.opacity(0.5))
                .lineLimit(2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .cosmicCard()
    }
}

struct SettingToggle: View {
    var title: String
    var subtitle: String
    var systemImage: String
    @Binding var isOn: Bool

    var body: some View {
        Toggle(isOn: $isOn) {
            Label {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.headline).foregroundStyle(.white)
                    Text(subtitle).font(.caption).foregroundStyle(.white.opacity(0.48))
                }
            } icon: {
                Image(systemName: systemImage)
                    .foregroundStyle(.white.opacity(0.72))
            }
        }
        .tint(.cosmicPurple)
    }
}

struct CategoryPicker: View {
    @Binding var selection: LifeCategory

    var body: some View {
        HStack(spacing: 0) {
            ForEach(LifeCategory.allCases) { category in
                Button {
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.85)) { selection = category }
                } label: {
                    Text(category.symbolText)
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(selection == category ? .white.opacity(0.12) : .clear, in: Capsule())
                }
                .accessibilityLabel(category.title)
            }
        }
        .padding(4)
        .background(.white.opacity(0.08), in: Capsule())
    }
}

struct SegmentedPicker<Item: Identifiable & Equatable>: View {
    @Binding var selection: Item
    var items: [Item]
    var title: (Item) -> String

    var body: some View {
        HStack(spacing: 0) {
            ForEach(items) { item in
                Button {
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.85)) { selection = item }
                } label: {
                    Text(title(item))
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .foregroundStyle(selection == item ? .white : .white.opacity(0.62))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background(selection == item ? .white.opacity(0.14) : .clear, in: Capsule())
                }
            }
        }
        .padding(4)
        .background(.white.opacity(0.08), in: Capsule())
    }
}

struct ChoiceButton<Content: View>: View {
    var isSelected: Bool
    var color: Color
    var action: () -> Void
    @ViewBuilder var label: Content

    var body: some View {
        Button(action: action) {
            label
                .font(.headline)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
                .background(.white.opacity(isSelected ? 0.14 : 0.08), in: RoundedRectangle(cornerRadius: 16))
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(isSelected ? color : .white.opacity(0.12), lineWidth: 1.2))
        }
    }
}

struct FieldLabel: View {
    var text: String

    init(_ text: String) {
        self.text = text
    }

    var body: some View {
        Text(text)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.white)
    }
}

struct CategoryIcon: View {
    var category: LifeCategory
    var size: CGFloat

    var body: some View {
        Image(systemName: category.icon)
            .font(.title2.weight(.bold))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(category.color.opacity(0.24), in: RoundedRectangle(cornerRadius: size * 0.28))
    }
}

struct DetailRow: View {
    var icon: String
    var label: String
    var value: String
    var color: Color

    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: icon)
                .frame(width: 44, height: 44)
                .background(.white.opacity(0.07), in: Circle())
                .foregroundStyle(color)
            VStack(alignment: .leading, spacing: 4) {
                Text(label)
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.45))
                Text(value)
                    .font(.body)
                    .foregroundStyle(.white)
            }
        }
    }
}

struct EnergyDots: View {
    var count: Int
    var color: Color

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<max(count, 0), id: \.self) { _ in
                Circle()
                    .fill(color)
                    .frame(width: 13, height: 13)
                    .shadow(color: color.opacity(0.8), radius: 5)
            }
        }
    }
}

struct NoticeView: View {
    var title: String
    var message: String
    var systemImage: String

    var body: some View {
        Label {
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.headline)
                Text(message).font(.subheadline).foregroundStyle(.white.opacity(0.64))
            }
        } icon: {
            Image(systemName: systemImage).foregroundStyle(.orange)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .cosmicCard(border: .orange.opacity(0.35))
    }
}

struct ToastView: View {
    var message: String

    var body: some View {
        Text(message)
            .font(.subheadline.weight(.bold))
            .foregroundStyle(.white)
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .background(Color.cosmicPurple, in: Capsule())
            .padding(.top, 14)
            .shadow(color: Color.cosmicPurple.opacity(0.55), radius: 18)
    }
}

struct PageDots: View {
    var count: Int
    var selected: Int

    var body: some View {
        HStack(spacing: 7) {
            ForEach(0..<count, id: \.self) { index in
                Capsule()
                    .fill(index == selected ? Color.cosmicPurple : Color.white.opacity(0.22))
                    .frame(width: index == selected ? 32 : 6, height: 6)
            }
        }
    }
}

struct OnboardingGraphic: View {
    var page: Int

    var body: some View {
        ZStack {
            switch page {
            case 0:
                ForEach(0..<5, id: \.self) { index in
                    Circle()
                        .fill(Color.cosmicPurple.opacity(0.58))
                        .frame(width: 72, height: 72)
                        .offset(x: CGFloat(index - 2) * 20, y: CGFloat(index % 2) * 16)
                        .shadow(color: .white.opacity(0.5), radius: 18)
                }
            case 1:
                HStack(spacing: 18) {
                    ForEach([Color.cosmicBlue, .yellow, .mint, .pink], id: \.description) { color in
                        RoundedRectangle(cornerRadius: 24)
                            .fill(color.opacity(0.72))
                            .frame(width: 54, height: 128)
                            .overlay(alignment: .bottom) {
                                VStack(spacing: 5) {
                                    ForEach(0..<3, id: \.self) { _ in Capsule().fill(.white.opacity(0.45)).frame(width: 34, height: 6) }
                                }
                                .padding(.bottom, 16)
                            }
                    }
                }
            case 2:
                HStack(spacing: 24) {
                    RoundedRectangle(cornerRadius: 16).stroke(Color.cosmicPurple.opacity(0.7)).frame(width: 118, height: 78).overlay(Text("Task").foregroundStyle(.white.opacity(0.65)))
                    Circle().fill(Color.cosmicPurple).frame(width: 22, height: 22).shadow(color: Color.cosmicPurple, radius: 18)
                    RoundedRectangle(cornerRadius: 38).fill(Color.cosmicPurple.opacity(0.9)).frame(width: 64, height: 128)
                }
            default:
                LazyVGrid(columns: [GridItem(.fixed(86)), GridItem(.fixed(86))], spacing: 20) {
                    ForEach([Color.cosmicPurple, .cyan, .pink, .yellow], id: \.description) { color in
                        RoundedRectangle(cornerRadius: 18)
                            .fill(color)
                            .frame(width: 70, height: 70)
                            .shadow(color: .white.opacity(0.45), radius: 16)
                    }
                }
            }
        }
    }
}

struct PrimaryCapsuleButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline.weight(.bold))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(LinearGradient(colors: [.cosmicPurple, .cosmicPink], startPoint: .leading, endPoint: .trailing), in: Capsule())
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
    }
}

struct SecondaryCapsuleButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline.weight(.semibold))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(.white.opacity(0.04), in: Capsule())
            .overlay(Capsule().stroke(.white.opacity(0.16)))
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
    }
}

struct SolidCapsuleButtonStyle: ButtonStyle {
    var color: Color

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline.weight(.bold))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(color, in: Capsule())
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
    }
}

extension View {
    func cosmicCard(border: Color = .cosmicPurple.opacity(0.28)) -> some View {
        background(.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 22))
            .overlay(RoundedRectangle(cornerRadius: 22).stroke(border, lineWidth: 1))
            .shadow(color: .cosmicPurple.opacity(0.18), radius: 20)
    }

    func styledInput() -> some View {
        padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(.white.opacity(0.12), in: Capsule())
            .overlay(Capsule().stroke(.white.opacity(0.10)))
            .foregroundStyle(.white)
    }
}

extension Color {
    static let cosmicPurple = Color(red: 0.45, green: 0.29, blue: 1.0)
    static let cosmicPink = Color(red: 0.69, green: 0.29, blue: 1.0)
    static let cosmicBlue = Color(red: 0.25, green: 0.42, blue: 1.0)

    init(hex: String) {
        var value = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        if value.count == 3 {
            value = value.map { "\($0)\($0)" }.joined()
        }
        var int: UInt64 = 0
        Scanner(string: value).scanHexInt64(&int)
        let red = Double((int >> 16) & 0xFF) / 255
        let green = Double((int >> 8) & 0xFF) / 255
        let blue = Double(int & 0xFF) / 255
        self.init(red: red, green: green, blue: blue)
    }
}
