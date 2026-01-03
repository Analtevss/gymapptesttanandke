//
//  ContentView.swift
//  gym app test
//
//  Created by Andy Tan on 2026-01-02.
//

import SwiftUI
import MapKit

// MARK: - Models
struct WorkoutSet: Identifiable, Hashable {
    let id = UUID()
    var exercise: String
    var reps: Int
    var weight: Double
    var date: Date
}

struct WorkoutPlanItem: Identifiable, Hashable {
    let id = UUID()
    var day: String
    var exercise: String
    var targetSets: Int
    var targetReps: Int
}

struct Exercise: Identifiable, Hashable {
    let id = UUID()
    var name: String
    var primaryMuscle: String
}

// MARK: - ViewModel
@Observable
class GymViewModel {
    // Workout state
    var isWorkoutActive: Bool = false
    var todaySets: [WorkoutSet] = []
    var history: [WorkoutSet] = []

    // Exercises/presets
    var exercises: [Exercise] = [
        .init(name: "Bench Press", primaryMuscle: "Chest"),
        .init(name: "Squat", primaryMuscle: "Quads"),
        .init(name: "Deadlift", primaryMuscle: "Back"),
        .init(name: "Overhead Press", primaryMuscle: "Shoulders"),
        .init(name: "Barbell Row", primaryMuscle: "Back")
    ]
    var presetExercises: [Exercise] = []

    // Metrics
    var dailyStreak: Int = 0

    var totalVolume: Double {
        history.reduce(0) { $0 + (Double($1.reps) * $1.weight) }
    }

    func startWorkout() {
        isWorkoutActive = true
        // If presets exist, seed today's sets with a first warmup placeholder
        for ex in presetExercises {
            let set = WorkoutSet(exercise: ex.name, reps: 5, weight: 45, date: Date())
            todaySets.append(set)
            history.insert(set, at: 0)
        }
        // Increment streak when starting a new workout (simple demo logic)
        dailyStreak += 1
    }

    func stopWorkout() {
        isWorkoutActive = false
        todaySets.removeAll()
    }

    func logSet(exercise: String, reps: Int, weight: Double) {
        let set = WorkoutSet(exercise: exercise, reps: reps, weight: weight, date: Date())
        todaySets.append(set)
        history.insert(set, at: 0)
    }

    func togglePreset(for exercise: Exercise) {
        if let idx = presetExercises.firstIndex(of: exercise) {
            presetExercises.remove(at: idx)
        } else {
            presetExercises.append(exercise)
        }
    }
}

// MARK: - Root
struct ContentView: View {
    @State private var vm = GymViewModel()
    @State private var showStartSheet = false

    enum MainSection { case home, exercise, feed, social, profile }
    @State private var selectedSection: MainSection = .home

    var body: some View {
        ZStack {
            HomeView(vm: vm, onStart: { showStartSheet = true }, selectedSection: $selectedSection)
        }
        .sheet(isPresented: $showStartSheet) {
            StartWorkoutSheet(vm: vm) {
                vm.startWorkout()
            } onStop: {
                vm.stopWorkout()
            }
            .presentationDetents([.medium, .large])
        }
        .preferredColorScheme(.dark)
    }
}

// MARK: - Home
struct HomeView: View {
    @Bindable var vm: GymViewModel
    var onStart: () -> Void
    @Binding var selectedSection: ContentView.MainSection

    @State private var showProfileSheet = false

    @State private var region = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 43.856, longitude: -79.337),
        span: MKCoordinateSpan(latitudeDelta: 0.08, longitudeDelta: 0.08)
    )
    @State private var topSegment: TopSegment = .singlePlayer

    enum TopSegment: String, CaseIterable, Identifiable {
        case singlePlayer = "Single Player"
        case myClub = "My Club"
        var id: String { rawValue }
    }

    private var topTitle: String {
        switch selectedSection {
        case .home: return "Home"
        case .exercise: return "Exercise"
        case .feed: return "Feed"
        case .social: return "Social"
        case .profile: return "Profile"
        }
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch selectedSection {
                case .home:
                    Map(coordinateRegion: $region)
                case .exercise:
                    ExercisesView(vm: vm)
                case .feed:
                    FeedView()
                default:
                    Map(coordinateRegion: $region)
                }
            }
            .ignoresSafeArea()
            
            // Floating profile button near top-right
            VStack {
                HStack {
                    Spacer()
                    Button {
                        showProfileSheet = true
                    } label: {
                        Circle()
                            .fill(.ultraThinMaterial)
                            .frame(width: 44, height: 44)
                            .overlay(Image(systemName: "person.crop.circle").font(.title3))
                            .shadow(radius: 4)
                    }
                    .padding(.trailing, 16)
                }
                .padding(.top, 96)
                Spacer()
            }
            .ignoresSafeArea(edges: .top)

            // Top centered title for current section
            VStack {
                Text(topTitle)
                    .font(.headline)
                    .bold()
                    .padding(.top, 8)
                Spacer()
            }
            .ignoresSafeArea(edges: .top)

            if selectedSection == .home {
                // Top hotbar under camera - single segmented container
                VStack {
                    HStack {
                        ZStack {
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(.ultraThinMaterial)
                            HStack(spacing: 0) {
                                segmentItem(title: "My Lobbies")
                                Divider().background(Color.primary.opacity(0.2))
                                segmentItem(title: "Local Area")
                                Divider().background(Color.primary.opacity(0.2))
                                segmentItem(title: "My Groups")
                            }
                        }
                    }
                    .padding(.horizontal)
                    .frame(height: 48)
                    Spacer()
                }
                .padding(.top, 56)
                .ignoresSafeArea(edges: .top)
            }

            // Bottom action bar
            VStack(spacing: 12) {
                // Quick metrics strip
                HStack(spacing: 12) {
                    metricPill(title: "Total workouts", value: "\(uniqueWorkoutDays())")
                    metricPill(title: "Streak", value: "\(vm.dailyStreak)")
                    metricPill(title: "Total volume", value: String(format: "%.0f", vm.totalVolume))
                }
                .padding(.horizontal)

                HStack {
                    Button { selectedSection = .home } label: {
                        selectableItem(title: "Home", systemImage: "globe.europe.africa.fill", isSelected: selectedSection == .home)
                    }
                    Spacer()
                    Button { selectedSection = .exercise } label: {
                        selectableItem(title: "Exercise", systemImage: "figure.strengthtraining.traditional", isSelected: selectedSection == .exercise)
                    }
                    Spacer()
                    Button {
                        onStart()
                    } label: {
                        VStack(spacing: 4) {
                            Image(systemName: "record.circle.fill")
                                .font(.system(size: 24, weight: .bold))
                                .foregroundStyle(.white)
                                .padding(12)
                                .background(Circle().fill(.blue))
                                .shadow(radius: 6)
                            Text("Record")
                                .font(.caption2)
                                .foregroundStyle(.primary)
                        }
                    }
                    Spacer()
                    Button { selectedSection = .feed } label: {
                        selectableItem(title: "Feed", systemImage: "map", isSelected: selectedSection == .feed)
                    }
                    Spacer()
                    bottomItem(title: "Social", systemImage: "person.2.fill")
                }
                .padding(.horizontal)
                .padding(.bottom, 8)
                .padding(.top, 6)
                .background(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(.ultraThinMaterial)
                        .ignoresSafeArea(edges: .bottom)
                )
            }
            .padding(.bottom, 40) // leave room for global + button overlay, lowered from 80
        }
        .sheet(isPresented: $showProfileSheet) {
            ProfileView()
                .presentationDetents([.fraction(0.25), .medium, .large])
                .presentationDragIndicator(.visible)
        }
    }

    private func metricPill(title: String, value: String) -> some View {
        HStack(spacing: 6) {
            Text(title).font(.caption2).foregroundStyle(.secondary)
            Text(value).font(.footnote).bold()
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(.ultraThinMaterial, in: Capsule())
    }

    private func bottomItem(title: String, systemImage: String) -> some View {
        VStack(spacing: 4) {
            Image(systemName: systemImage)
            Text(title).font(.caption2)
        }
        .foregroundStyle(.primary)
    }

    private func selectableItem(title: String, systemImage: String, isSelected: Bool) -> some View {
        VStack(spacing: 4) {
            Image(systemName: systemImage)
                .padding(8)
                .background(
                    Circle()
                        .fill(isSelected ? Color.blue.opacity(0.25) : Color.clear)
                )
            Text(title).font(.caption2)
        }
        .foregroundStyle(.primary)
    }

    private func uniqueWorkoutDays() -> Int {
        let days = Set(vm.history.map { Calendar.current.startOfDay(for: $0.date) })
        return days.count
    }
    
    private func hotbarItem(title: String) -> some View {
        Text(title)
            .font(.callout)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(.ultraThinMaterial)
            )
    }

    private func segmentItem(title: String) -> some View {
        Text(title)
            .font(.callout)
            .frame(maxWidth: .infinity)
    }
}

struct StatCard: View {
    var title: String
    var value: String

    var body: some View {
        VStack(alignment: .leading) {
            Text(title).font(.caption).foregroundStyle(.secondary)
            Text(value).font(.title2).bold()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(RoundedRectangle(cornerRadius: 12).fill(.ultraThinMaterial))
    }
}

// MARK: - Start Workout Sheet
struct StartWorkoutSheet: View {
    @Bindable var vm: GymViewModel
    var onStart: () -> Void
    var onStop: () -> Void

    @State private var selectedExercise: Exercise?
    @State private var reps: Int = 5
    @State private var weight: Double = 135

    var body: some View {
        NavigationStack {
            Form {
                if vm.isWorkoutActive {
                    Section("Log Set") {
                        Picker("Exercise", selection: $selectedExercise) {
                            ForEach(vm.exercises) { ex in
                                Text(ex.name).tag(Optional(ex))
                            }
                        }
                        Stepper(value: $reps, in: 1...50) { HStack { Text("Reps"); Spacer(); Text("\(reps)") } }
                        HStack {
                            Text("Weight (lb)")
                            Spacer()
                            TextField("Weight", value: $weight, format: .number)
                                .keyboardType(.decimalPad)
                                .multilineTextAlignment(.trailing)
                                .frame(maxWidth: 120)
                        }
                        Button {
                            let name = selectedExercise?.name ?? vm.exercises.first?.name ?? "Bench Press"
                            vm.logSet(exercise: name, reps: reps, weight: weight)
                        } label: {
                            Label("Add Set", systemImage: "plus.circle.fill")
                        }

                        if !vm.todaySets.isEmpty {
                            ForEach(vm.todaySets) { set in
                                HStack {
                                    Text(set.exercise)
                                    Spacer()
                                    Text("\(set.reps)x @ \(Int(set.weight))")
                                        .monospaced()
                                }
                            }
                        }
                    }

                    Section {
                        Button(role: .destructive) { onStop() } label: { Label("End Workout", systemImage: "stop.circle.fill") }
                    }
                } else {
                    Section("THINKING / Setup") {
                        Text("Preset exercises to seed your workout when you start.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                        ForEach(vm.exercises) { ex in
                            Button {
                                vm.togglePreset(for: ex)
                            } label: {
                                HStack {
                                    Image(systemName: vm.presetExercises.contains(ex) ? "checkmark.circle.fill" : "circle")
                                    VStack(alignment: .leading) {
                                        Text(ex.name)
                                        Text(ex.primaryMuscle).font(.caption).foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                }
                            }
                        }
                    }
                    Section {
                        Button { onStart() } label: { Label("Start Workout", systemImage: "play.circle.fill") }
                            .buttonStyle(.borderedProminent)
                    }
                }
            }
            .navigationTitle(vm.isWorkoutActive ? "Workout" : "Get Ready")
        }
    }
}

// MARK: - Exercises
struct ExercisesView: View {
    @Bindable var vm: GymViewModel
    @State private var showAdd = false
    @State private var name = ""
    @State private var muscle = ""

    @State private var searchQuery: String = ""
    @State private var selectedMuscle: String = ""

    private var availableMuscles: [String] {
        let muscles = Set(vm.exercises.map { $0.primaryMuscle })
        return muscles.sorted()
    }

    private var filteredExercises: [Exercise] {
        vm.exercises.filter { ex in
            (selectedMuscle.isEmpty || ex.primaryMuscle == selectedMuscle) &&
            (searchQuery.isEmpty || ex.name.localizedCaseInsensitiveContains(searchQuery) || ex.primaryMuscle.localizedCaseInsensitiveContains(searchQuery))
        }
    }

    private var gridColumns: [GridItem] {
        [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    // Header row
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Exercise Library").font(.title2).bold()
                            Text("\(filteredExercises.count) exercises available").font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button { showAdd = true } label: {
                            Label("Add Exercise", systemImage: "plus")
                                .font(.callout.weight(.semibold))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(RoundedRectangle(cornerRadius: 10).fill(.blue))
                                .foregroundStyle(.white)
                        }
                    }

                    // Search & filter row
                    HStack(spacing: 12) {
                        HStack(spacing: 8) {
                            Image(systemName: "magnifyingglass")
                            TextField("Search exercises...", text: $searchQuery)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                        }
                        .padding(10)
                        .background(RoundedRectangle(cornerRadius: 10).fill(.ultraThinMaterial))

                        Menu {
                            Picker("All Muscles", selection: $selectedMuscle) {
                                Text("All Muscles").tag("")
                                ForEach(availableMuscles, id: \.self) { muscle in
                                    Text(muscle).tag(muscle)
                                }
                            }
                        } label: {
                            HStack {
                                Text(selectedMuscle.isEmpty ? "All Muscles" : selectedMuscle)
                                Image(systemName: "chevron.down")
                            }
                            .font(.callout)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .background(RoundedRectangle(cornerRadius: 10).fill(.ultraThinMaterial))
                        }
                    }

                    // Grid of exercise cards
                    LazyVGrid(columns: gridColumns, spacing: 12) {
                        ForEach(filteredExercises) { ex in
                            NavigationLink {
                                ExerciseDetailView(exercise: ex)
                            } label: {
                                VStack(alignment: .leading, spacing: 8) {
                                    HStack {
                                        Text(ex.primaryMuscle.uppercased())
                                            .font(.caption2).bold()
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 4)
                                            .background(RoundedRectangle(cornerRadius: 6).fill(Color.blue.opacity(0.15)))
                                        Spacer()
                                        Text("barbell")
                                            .font(.caption2)
                                            .foregroundStyle(.secondary)
                                    }
                                    Text(ex.name)
                                        .font(.headline)
                                    Text("A classic move to build strength in your \(ex.primaryMuscle.lowercased()).")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(2)
                                }
                                .padding(12)
                                .background(RoundedRectangle(cornerRadius: 12).fill(.ultraThinMaterial))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding()
            }
            .navigationTitle("")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { EmptyView() }
            }
            .sheet(isPresented: $showAdd) {
                NavigationStack {
                    Form {
                        TextField("Exercise name", text: $name)
                        TextField("Primary muscle", text: $muscle)
                    }
                    .navigationTitle("New Exercise")
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) { Button("Cancel") { showAdd = false } }
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Save") {
                                guard !name.trimmingCharacters(in: .whitespaces).isEmpty,
                                      !muscle.trimmingCharacters(in: .whitespaces).isEmpty else { return }
                                vm.exercises.append(.init(name: name, primaryMuscle: muscle))
                                name = ""; muscle = ""; showAdd = false
                            }
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Social
struct SocialView: View {
    @State private var search = ""
    @State private var friends: [String] = ["Alex", "Sam", "Jordan"]

    var body: some View {
        NavigationStack {
            List {
                Section {
                    TextField("Search people", text: $search)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }
                Section("Connections") {
                    ForEach(filteredFriends, id: \.self) { name in
                        HStack {
                            Circle().fill(.blue.opacity(0.2)).frame(width: 36, height: 36)
                                .overlay(Image(systemName: "person.fill").foregroundStyle(.blue))
                            Text(name)
                            Spacer()
                            Button("Add") {}
                                .buttonStyle(.bordered)
                        }
                    }
                }
            }
            .navigationTitle("Social")
        }
    }

    var filteredFriends: [String] {
        guard !search.isEmpty else { return friends }
        return friends.filter { $0.localizedCaseInsensitiveContains(search) }
    }
}

struct ProfileView: View {
    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Image(systemName: "person.crop.circle.fill")
                    .font(.system(size: 64))
                    .padding(.top)
                Text("Your Profile")
                    .font(.title2)
                    .bold()
                Spacer()
            }
            .padding()
            .navigationTitle("Profile")
        }
    }
}

// MARK: - Feed
struct FeedPost: Identifiable, Hashable {
    let id = UUID()
    var author: String
    var description: String
    var location: String?
    var imageName: String? // Placeholder for demo; real app would use Photos picker
    var date: Date
}

struct FeedView: View {
    @State private var posts: [FeedPost] = [
        .init(author: "Alex", description: "Great chest day!", location: "Downtown Gym", imageName: nil, date: .now),
        .init(author: "Sam", description: "Leg progress this week.", location: nil, imageName: nil, date: .now)
    ]
    @State private var showComposer = false

    var body: some View {
        NavigationStack {
            List {
                ForEach(posts) { post in
                    VStack(alignment: .leading, spacing: 10) {
                        // Header
                        HStack(spacing: 8) {
                            Image(systemName: "person.circle.fill").font(.title3)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(post.author).bold()
                                HStack(spacing: 6) {
                                    Text(post.date, style: .relative).font(.caption).foregroundStyle(.secondary)
                                    if let loc = post.location, !loc.isEmpty { Text("• ") + Text(loc).font(.caption) }
                                }
                            }
                            Spacer()
                            Image(systemName: "ellipsis").rotationEffect(.degrees(90)).foregroundStyle(.secondary)
                        }
                        // Content text
                        if !post.description.isEmpty {
                            Text(post.description)
                        }
                        // Media preview (placeholder grid)
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color.blue.opacity(0.15))
                            .frame(height: 180)
                            .overlay(Image(systemName: post.imageName ?? "photo.on.rectangle").font(.largeTitle))
                        // Metrics row
                        HStack(spacing: 16) {
                            Label("5.8KM", systemImage: "figure.walk")
                            Label("1:03:07", systemImage: "clock")
                            Label("11:18/KM", systemImage: "speedometer")
                            Spacer()
                            HStack(spacing: 16) {
                                Label("46", systemImage: "heart")
                                Image(systemName: "bubble.right")
                                Image(systemName: "square.and.arrow.up")
                            }
                        }
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    }
                    .padding(12)
                    .background(RoundedRectangle(cornerRadius: 12).fill(.ultraThinMaterial))
                }
            }
            .listStyle(.plain)
            .navigationTitle("Feed")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showComposer = true } label: { Label("Post", systemImage: "square.and.pencil") }
                }
            }
            .sheet(isPresented: $showComposer) {
                PostComposer { newPost in
                    posts.insert(newPost, at: 0)
                }
            }
        }
    }
}

struct PostComposer: View {
    @Environment(\.dismiss) private var dismiss
    @State private var author: String = "You"
    @State private var description: String = ""
    @State private var location: String = ""
    @State private var useSampleImage = false

    var onPost: (FeedPost) -> Void

    var body: some View {
        NavigationStack {
            Form {
                Section("Content") {
                    TextField("Description", text: $description, axis: .vertical)
                    Toggle("Attach sample image", isOn: $useSampleImage)
                }
                Section("Location (optional)") {
                    TextField("Where did you post it?", text: $location)
                }
            }
            .navigationTitle("New Post")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Post") {
                        let post = FeedPost(author: author, description: description, location: location.isEmpty ? nil : location, imageName: useSampleImage ? "photo" : nil, date: .now)
                        onPost(post)
                        dismiss()
                    }
                    .disabled(description.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
}

// MARK: - Exercise Detail View
struct ExerciseDetailView: View {
    var exercise: Exercise
    @State private var isFemale: Bool = false

    var body: some View {
        VStack(spacing: 24) {
            // Toggle silhouette gender (optional)
            HStack {
                Spacer()
                Button {
                    withAnimation(.easeInOut) { isFemale.toggle() }
                } label: {
                    Image(systemName: isFemale ? "figure.stand.dress" : "figure.stand")
                        .font(.title2)
                        .padding(8)
                        .background(Capsule().fill(.ultraThinMaterial))
                }
            }
            // Minimal anatomy diagram
            ZStack {
                // Base silhouette with dark blue fill
                BodySilhouette()
                    .fill(Color.blue.opacity(0.35))

                // Primary muscles highlighted (bright orange)
                ForEach(primaryRegions(for: exercise.primaryMuscle), id: \.self) { region in
                    region
                        .fill(Color.orange)
                        .opacity(0.9)
                }

                // Secondary muscles (bright yellow)
                ForEach(secondaryRegions(for: exercise.primaryMuscle), id: \.self) { region in
                    region
                        .fill(Color.yellow)
                        .opacity(0.5)
                }
            }
            .frame(height: 360)
            .padding()
            .background(RoundedRectangle(cornerRadius: 16).fill(.ultraThinMaterial))

            Spacer()
        }
        .padding()
        .navigationTitle(exercise.name)
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: - Region mapping
    private func primaryRegions(for muscle: String) -> [MuscleRegion] {
        let m = muscle.lowercased()
        if m.contains("chest") { return [.pecs] }
        if m.contains("quad") { return [.quads] }
        if m.contains("hamstring") { return [.hamstrings] }
        if m.contains("back") { return [.lats, .upperBack] }
        if m.contains("shoulder") { return [.delts] }
        if m.contains("bicep") { return [.biceps] }
        if m.contains("tricep") { return [.triceps] }
        if m.contains("glute") { return [.glutes] }
        if m.contains("calf") { return [.calves] }
        return [.core]
    }

    private func secondaryRegions(for muscle: String) -> [MuscleRegion] {
        let m = muscle.lowercased()
        if m.contains("chest") { return [.triceps, .delts] }
        if m.contains("quad") { return [.glutes, .calves] }
        if m.contains("back") { return [.biceps, .rearDelts] }
        if m.contains("shoulder") { return [.triceps, .upperBack] }
        if m.contains("bicep") { return [.forearms] }
        if m.contains("tricep") { return [.forearms] }
        if m.contains("glute") { return [.hamstrings, .quads] }
        return []
    }
}

// MARK: - Simple silhouette and regions
struct BodySilhouette: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width, h = rect.height
        let mid = w/2
        // Head
        p.addEllipse(in: CGRect(x: mid-20, y: 10, width: 40, height: 40))
        // Torso
        p.addRoundedRect(in: CGRect(x: mid-45, y: 50, width: 90, height: 120), cornerSize: CGSize(width: 20, height: 20))
        // Arms
        p.addRoundedRect(in: CGRect(x: mid-100, y: 60, width: 50, height: 30), cornerSize: CGSize(width: 15, height: 15))
        p.addRoundedRect(in: CGRect(x: mid+50, y: 60, width: 50, height: 30), cornerSize: CGSize(width: 15, height: 15))
        // Hips
        p.addRoundedRect(in: CGRect(x: mid-40, y: 170, width: 80, height: 40), cornerSize: CGSize(width: 20, height: 20))
        // Legs
        p.addRoundedRect(in: CGRect(x: mid-35, y: 210, width: 30, height: 120), cornerSize: CGSize(width: 12, height: 12))
        p.addRoundedRect(in: CGRect(x: mid+5, y: 210, width: 30, height: 120), cornerSize: CGSize(width: 12, height: 12))
        return p
    }
}

enum MuscleRegion: Hashable {
    case pecs, delts, rearDelts, lats, upperBack, biceps, triceps, forearms, core, quads, hamstrings, glutes, calves

    var path: BodyRegionPath {
        switch self {
        case .pecs: return BodyRegionPath { rect in
            var p = Path()
            p.addRoundedRect(in: CGRect(x: rect.midX-45, y: 72, width: 40, height: 36), cornerSize: CGSize(width: 10, height: 10))
            p.addRoundedRect(in: CGRect(x: rect.midX+5, y: 72, width: 40, height: 36), cornerSize: CGSize(width: 10, height: 10))
            return p
        }
        case .delts: return BodyRegionPath { rect in
            var p = Path()
            p.addRoundedRect(in: CGRect(x: rect.midX-66, y: 58, width: 36, height: 28), cornerSize: CGSize(width: 10, height: 10))
            p.addRoundedRect(in: CGRect(x: rect.midX+30, y: 58, width: 36, height: 28), cornerSize: CGSize(width: 10, height: 10))
            return p
        }
        case .rearDelts: return BodyRegionPath { rect in
            var p = Path()
            p.addRoundedRect(in: CGRect(x: rect.midX-60, y: 90, width: 30, height: 20), cornerSize: CGSize(width: 8, height: 8))
            p.addRoundedRect(in: CGRect(x: rect.midX+30, y: 90, width: 30, height: 20), cornerSize: CGSize(width: 8, height: 8))
            return p
        }
        case .lats: return BodyRegionPath { rect in
            var p = Path()
            p.addRoundedRect(in: CGRect(x: rect.midX-70, y: 120, width: 50, height: 46), cornerSize: CGSize(width: 10, height: 10))
            p.addRoundedRect(in: CGRect(x: rect.midX+20, y: 120, width: 50, height: 46), cornerSize: CGSize(width: 10, height: 10))
            return p
        }
        case .upperBack: return BodyRegionPath { rect in
            var p = Path()
            p.move(to: CGPoint(x: rect.midX-40, y: 110))
            p.addLine(to: CGPoint(x: rect.midX+40, y: 110))
            p.addLine(to: CGPoint(x: rect.midX+30, y: 140))
            p.addLine(to: CGPoint(x: rect.midX-30, y: 140))
            p.closeSubpath()
            return p
        }
        case .biceps: return BodyRegionPath { rect in
            var p = Path()
            p.addRoundedRect(in: CGRect(x: rect.midX-100, y: 80, width: 40, height: 20), cornerSize: CGSize(width: 8, height: 8))
            p.addRoundedRect(in: CGRect(x: rect.midX+60, y: 80, width: 40, height: 20), cornerSize: CGSize(width: 8, height: 8))
            return p
        }
        case .triceps: return BodyRegionPath { rect in
            var p = Path()
            p.addRoundedRect(in: CGRect(x: rect.midX-100, y: 100, width: 40, height: 20), cornerSize: CGSize(width: 8, height: 8))
            p.addRoundedRect(in: CGRect(x: rect.midX+60, y: 100, width: 40, height: 20), cornerSize: CGSize(width: 8, height: 8))
            return p
        }
        case .forearms: return BodyRegionPath { rect in
            var p = Path()
            p.addRoundedRect(in: CGRect(x: rect.midX-100, y: 120, width: 40, height: 20), cornerSize: CGSize(width: 8, height: 8))
            p.addRoundedRect(in: CGRect(x: rect.midX+60, y: 120, width: 40, height: 20), cornerSize: CGSize(width: 8, height: 8))
            return p
        }
        case .core: return BodyRegionPath { rect in
            var p = Path()
            p.addRoundedRect(in: CGRect(x: rect.midX-28, y: 120, width: 56, height: 70), cornerSize: CGSize(width: 12, height: 12))
            return p
        }
        case .quads: return BodyRegionPath { rect in
            var p = Path()
            p.addRoundedRect(in: CGRect(x: rect.midX-35, y: 210, width: 30, height: 64), cornerSize: CGSize(width: 10, height: 10))
            p.addRoundedRect(in: CGRect(x: rect.midX+5, y: 210, width: 30, height: 64), cornerSize: CGSize(width: 10, height: 10))
            return p
        }
        case .hamstrings: return BodyRegionPath { rect in
            var p = Path()
            p.addRoundedRect(in: CGRect(x: rect.midX-35, y: 274, width: 30, height: 56), cornerSize: CGSize(width: 10, height: 10))
            p.addRoundedRect(in: CGRect(x: rect.midX+5, y: 274, width: 30, height: 56), cornerSize: CGSize(width: 10, height: 10))
            return p
        }
        case .glutes: return BodyRegionPath { rect in
            Path(roundedRect: CGRect(x: rect.midX-34, y: 178, width: 68, height: 34), cornerSize: CGSize(width: 12, height: 12))
        }
        case .calves: return BodyRegionPath { rect in
            var p = Path()
            p.addRoundedRect(in: CGRect(x: rect.midX-35, y: 310, width: 30, height: 40), cornerSize: CGSize(width: 8, height: 8))
            p.addRoundedRect(in: CGRect(x: rect.midX+5, y: 310, width: 30, height: 40), cornerSize: CGSize(width: 8, height: 8))
            return p
        }
        }
    }
}

struct BodyRegionPath: Shape, Identifiable, Hashable {
    let id = UUID()
    let builder: (CGRect) -> Path

    func path(in rect: CGRect) -> Path { builder(rect) }
}

#Preview { ContentView() }

