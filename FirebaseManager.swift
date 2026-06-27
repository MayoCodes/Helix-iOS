import Foundation
import FirebaseAuth
import FirebaseFirestore
import FirebaseCore
import GoogleSignIn
import Combine
import UIKit

@MainActor
class FirebaseManager: ObservableObject {
    static let shared = FirebaseManager()
    private let db = Firestore.firestore()

    @Published var currentUser: User? = nil
    @Published var userData: UserData = UserData()
    @Published var petData: PetData = PetData()
    @Published var userPets: [String: PetData] = [:]
    @Published var currentPetId: String? = nil
    @Published var isLoading: Bool = false
    @Published var loadingMessage: String = "Loading…"
    @Published var alert: AlertData? = nil
    @Published var isLoggedIn: Bool = false
    @Published var hasPets: Bool = false

    private var authHandle: AuthStateDidChangeListenerHandle?

    private var lastLoadedUID: String? = nil

    init() {
        authHandle = Auth.auth().addStateDidChangeListener { [weak self] _, user in
            Task { @MainActor in
                self?.currentUser = user
                if let user = user {
                    self?.isLoggedIn = true
                    // Avoid re-loading if we already loaded for this UID
                    guard self?.lastLoadedUID != user.uid else { return }
                    self?.lastLoadedUID = user.uid
                    await self?.loadPetData(userId: user.uid)
                } else {
                    self?.isLoggedIn = false
                    self?.hasPets = false
                    self?.lastLoadedUID = nil
                }
            }
        }
    }

    deinit {
        if let handle = authHandle { Auth.auth().removeStateDidChangeListener(handle) }
    }

    // MARK: - Auth
    func signIn(email: String, password: String) async throws {
        try await Auth.auth().signIn(withEmail: email, password: password)
    }

    func signUp(email: String, password: String, displayName: String) async throws {
        let result = try await Auth.auth().createUser(withEmail: email, password: password)
        let changeRequest = result.user.createProfileChangeRequest()
        changeRequest.displayName = displayName
        try await changeRequest.commitChanges()
    }

    func signOut() throws {
        try Auth.auth().signOut()
        isLoggedIn = false
        hasPets = false
        currentPetId = nil
        userPets = [:]
        lastLoadedUID = nil
    }

    func signInWithGoogle() async throws {
        guard let clientID = FirebaseApp.app()?.options.clientID else {
            throw NSError(domain: "Helix", code: 0,
                          userInfo: [NSLocalizedDescriptionKey: "Missing Firebase client ID."])
        }
        let config = GIDConfiguration(clientID: clientID)
        GIDSignIn.sharedInstance.configuration = config

        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let rootVC = windowScene.windows.first?.rootViewController else {
            throw NSError(domain: "Helix", code: 0,
                          userInfo: [NSLocalizedDescriptionKey: "Could not find root view controller."])
        }

        let result = try await GIDSignIn.sharedInstance.signIn(withPresenting: rootVC)
        guard let idToken = result.user.idToken?.tokenString else {
            throw NSError(domain: "Helix", code: 0,
                          userInfo: [NSLocalizedDescriptionKey: "Missing Google ID token."])
        }
        let credential = GoogleAuthProvider.credential(
            withIDToken: idToken,
            accessToken: result.user.accessToken.tokenString
        )
        // Auth state listener will fire and call loadPetData — don't call it manually here
        // to avoid a race condition between the listener and this call.
        _ = try await Auth.auth().signIn(with: credential)
    }

    var trainerName: String {
        currentUser?.displayName ?? currentUser?.email?.components(separatedBy: "@").first ?? "Trainer"
    }

    // MARK: - Load
    func loadPetData(userId uid: String) async {
        let userId = uid
        isLoading = true
        loadingMessage = "Loading your pets…"
        do {
            let userDoc = try await db.collection("users").document(userId).getDocument()
            let petsSnap = try await db.collection("users").document(userId).collection("pets").getDocuments()

            if let rawUserData = userDoc.data()?["userData"] {
                let cleanUserData = scrubNaN(rawUserData)
                if let userDataJSON = try? JSONSerialization.data(withJSONObject: cleanUserData) {
                    let decoder = JSONDecoder()
                    if var decoded = try? decoder.decode(UserData.self, from: userDataJSON) {
                        decoded.costTracking.sanitize()
                        // Migrate old budget 200 -> 500
                        if decoded.costTracking.monthlyBudget == 200 {
                            decoded.costTracking.monthlyBudget = 500
                            decoded.costTracking.budgetRemaining = min(500, decoded.costTracking.budgetRemaining + 300)
                        }
                        // Give users with 0 coins their starting balance
                        if decoded.coins <= 0 {
                            decoded.coins = 500
                        }
                        userData = decoded
                    } else {
                        print("⚠️ Failed to decode userData — keeping defaults")
                    }
                }
            } else {
                // Brand new user doc with no userData field
                userData.coins = 500
                userData.costTracking.monthlyBudget = 500
                userData.costTracking.budgetRemaining = 500
            }

            if !petsSnap.documents.isEmpty {
                userPets = [:]
                for doc in petsSnap.documents {
                    let rawData = scrubNaN(doc.data()) as! [String: Any]
                    if let petJSON = try? JSONSerialization.data(withJSONObject: rawData) {
                        let decoder = JSONDecoder()
                        do {
                            var decoded = try decoder.decode(PetData.self, from: petJSON)
                            decoded.sanitizeStats()
                            userPets[doc.documentID] = decoded
                        } catch {
                            print("⚠️ Pet decode error \(doc.documentID): \(error)")
                        }
                    }
                }
                var activePetId = userDoc.data()?["currentPetId"] as? String
                if activePetId == nil || userPets[activePetId!] == nil {
                    activePetId = userPets.keys.first
                }
                currentPetId = activePetId
                if let id = currentPetId, let pet = userPets[id] {
                    petData = pet
                    updateStatsOverTime()
                    // Persist the decayed stats and any budget reset back to Firebase
                    await savePetData()
                }
                hasPets = true
            } else {
                hasPets = false
            }
        } catch {
            showAlert("Error loading data: \(error.localizedDescription)", type: .error)
        }
        isLoading = false
    }

    // MARK: - Save
    func savePetData() async {
        guard let userId = currentUser?.uid, let petId = currentPetId else { return }
        petData.lastUpdated = Date().timeIntervalSince1970 * 1000
        if userData.coins < 0 { userData.coins = 0 }
        petData.sanitizeStats()
        userData.costTracking.sanitize()
        userPets[petId] = petData
        do {
            let petEncoded  = try JSONEncoder().encode(petData)
            let userEncoded = try JSONEncoder().encode(userData)
            guard var petDict  = try JSONSerialization.jsonObject(with: petEncoded)  as? [String: Any],
                  var userDict = try JSONSerialization.jsonObject(with: userEncoded) as? [String: Any] else { return }
            // Scrub every NSNumber that carries NaN/Inf — Firestore will throw on these
            petDict  = scrubNaN(petDict)  as! [String: Any]
            userDict = scrubNaN(userDict) as! [String: Any]
            try await db.collection("users").document(userId).collection("pets").document(petId).setData(petDict)
            try await db.collection("users").document(userId).setData(["currentPetId": petId, "userData": userDict], merge: true)
        } catch {
            print("Save error: \(error)")
        }
    }

    /// Recursively replaces any NaN/Inf NSNumber with 0, and recurses into nested dicts/arrays.
    private func scrubNaN(_ value: Any) -> Any {
        switch value {
        case let dict as [String: Any]:
            return dict.mapValues { scrubNaN($0) }
        case let arr as [Any]:
            return arr.map { scrubNaN($0) }
        case let num as NSNumber:
            let d = num.doubleValue
            if d.isNaN || d.isInfinite { return NSNumber(value: 0) }
            return num
        default:
            return value
        }
    }

    // MARK: - Create Pet
    func createPet(name: String, type: String) async {
        guard let userId = currentUser?.uid else { return }
        isLoading = true
        loadingMessage = "Creating \(name)…"
        let newId = String(Int(Date().timeIntervalSince1970 * 1000))
        let now = Date().timeIntervalSince1970 * 1000
        var newPet = PetData()
        newPet.name = name
        newPet.type = type
        newPet.personality = randomPersonality(for: type)
        newPet.adoptionDate = now
        newPet.lastUpdated = now
        newPet.lastTaskReset = now
        userPets[newId] = newPet
        currentPetId = newId
        petData = newPet
        hasPets = true
        await savePetData()
        isLoading = false
    }

    // MARK: - Switch Pet
    func selectPet(id: String) async {
        guard let pet = userPets[id], id != currentPetId else { return }
        isLoading = true
        loadingMessage = "Loading \(pet.name)…"
        currentPetId = id
        petData = pet
        updateUI()
        await savePetData()
        isLoading = false
    }

    // MARK: - Care Actions
    func feedPet() async {
        let cost = 2
        ensureCT()
        guard userData.coins >= cost else { showAlert("Not enough coins!", type: .error); return }
        guard userData.costTracking.budgetRemaining >= cost else { showAlert("Monthly budget exceeded!", type: .error); return }
        guard petData.fullness <= 80 else { showAlert("Your pet is already full!", type: .warning); return }
        spend(cost, category: "food")
        petData.fullness = min(100, petData.fullness + 33)
        petData.health = min(100, petData.health + 5)
        petData.happiness = min(100, petData.happiness + 10)
        gainXP(10)
        updateUI()
        await savePetData()
    }

    func playWithPet() async {
        let cost = 2
        ensureCT()
        guard userData.coins >= cost else { showAlert("Not enough coins!", type: .error); return }
        guard userData.costTracking.budgetRemaining >= cost else { showAlert("Monthly budget exceeded!", type: .error); return }
        guard petData.energy >= 20 else { showAlert("Your pet is too tired to play!", type: .warning); return }
        spend(cost, category: "toy")
        petData.happiness = min(100, petData.happiness + 33)
        petData.energy = max(0, petData.energy - 15)
        petData.fullness = max(0, petData.fullness - 10)
        gainXP(15)
        updateUI()
        await savePetData()
    }

    func restPet() async {
        guard petData.energy <= 80 else { showAlert("Not tired right now!", type: .warning); return }
        petData.energy = min(100, petData.energy + 40)
        petData.health = min(100, petData.health + 5)
        gainXP(5)
        updateUI()
        await savePetData()
    }

    func healthCheck() async {
        let cost = 50
        ensureCT()
        guard userData.coins >= cost else { showAlert("Need $50 for a vet visit!", type: .error); return }
        guard userData.costTracking.budgetRemaining >= cost else { showAlert("Monthly budget exceeded!", type: .error); return }
        spend(cost, category: "vet")
        petData.health = 100
        gainXP(20)
        updateUI()
        await savePetData()
        var msg = "Vet check complete! ✅ Your pet is healthy!"
        if petData.fullness < 30 { msg += "\nBut feed them soon!" }
        showAlert(msg, type: .success)
    }

    // MARK: - Tasks
    func completeTask(_ task: TaskItem) async {
        if petData.tasksCompleted[task.id] == true { return }
        petData.tasksCompleted[task.id] = true
        userData.coins += task.coins
        petData.bond = min(100, (petData.bond + Double(task.bond)).sanitized)
        petData.happiness = min(100, petData.happiness + 10)
        gainXP(Double(task.bond))
        checkAge()
        updateUI()
        await savePetData()
        showAlert("Task done! +\(task.coins) coins, +\(task.bond) bond! 🎉", type: .success)
    }

    func checkAndResetDailyTasks() {
        let hrs = (Date().timeIntervalSince1970 * 1000 - petData.lastTaskReset) / 3_600_000
        if hrs >= 24 {
            petData.tasksCompleted = [:]
            petData.lastTaskReset = Date().timeIntervalSince1970 * 1000
            petData.usingAITasks = false
            Task { await savePetData() }
        }
    }

    var activeTasks: [TaskItem] {
        if petData.usingAITasks && !petData.aiTasks.isEmpty { return petData.aiTasks }
        return PET_TRAITS[petData.type]?.tasks ?? []
    }

    var remainingTaskCount: Int {
        activeTasks.filter { petData.tasksCompleted[$0.id] != true }.count
    }

    // MARK: - AI Tasks

    /// Your deployed Cloudflare Worker URL — set this once and never touch the API key in Swift.
    private let aiProxyURL = "https://helix-groq.helixfbla.workers.dev/"

    func generateAITasks() async {
        guard let species = PET_TRAITS[petData.type] else { return }

        let themeExamples: String
        switch petData.type {
        case "a": // Cat — study/read/learn, linked to cat care
            themeExamples = """
            Each task must involve studying, reading, or learning AND connect to caring for \(petData.name).
            e.g. 'Read for 20 min while \(petData.name) naps on your lap',
                 'Research one fun cat behavior fact and try it with \(petData.name)',
                 'Study for 30 min with \(petData.name) sitting nearby',
                 'Write in your journal about something \(petData.name) did today',
                 'Watch a documentary with \(petData.name) curled up next to you'
            """
        case "b": // Dog — exercise/activity, linked to dog care
            themeExamples = """
            Each task must involve physical activity or exercise AND connect to caring for \(petData.name).
            e.g. 'Go for a 20-min walk (imagine taking \(petData.name) with you)',
                 'Do a workout and dedicate it to keeping up with \(petData.name)\'s energy',
                 'Stretch for 10 min — the kind of warmup you\'d do before playing fetch',
                 'Run for 15 min in honor of \(petData.name)\'s favorite activity',
                 'Do 3 sets of exercises while thinking about training \(petData.name)'
            """
        default: // Bird — social/connect, linked to bird care
            themeExamples = """
            Each task must involve socializing or connecting with someone AND connect to caring for \(petData.name).
            e.g. 'Call a friend and tell them something funny \(petData.name) did',
                 'Text someone you miss — \(petData.name) hates when you isolate yourself',
                 'Spend 30 min with someone in person, the way \(petData.name) loves company',
                 'Share a photo or story about \(petData.name) with someone today',
                 'Have a real conversation and be present — \(petData.name) models this'
            """
        }

        let prompt = """
        Generate 3 unique creative daily tasks for someone who owns \(petData.name), a \(species.name).
        STRICT RULE: Every task must blend TWO things: (1) improving the owner's life, AND (2) a genuine connection to caring for or bonding with \(petData.name).
        The pet should feel like the reason or motivation for doing the task — not just mentioned at the end.
        \(themeExamples)
        Vary the durations. Be specific, warm, and personal — not generic or corporate.
        Return ONLY a JSON array, no markdown, no backticks, no explanation:
        [{"id":"ai_0","name":"task name","duration":"X min","coins":N,"bond":N},{"id":"ai_1",...},{"id":"ai_2",...}]
        Coins 5-15, Bond 10-30, Duration 5-30 min.
        """
        do {
            guard let url = URL(string: aiProxyURL) else {
                showAlert("AI proxy not configured.", type: .warning); return
            }
            var req = URLRequest(url: url)
            req.httpMethod = "POST"
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            // Send bundle ID so the Worker can verify requests come from your app
            req.setValue(Bundle.main.bundleIdentifier ?? "", forHTTPHeaderField: "X-App-Bundle")
            req.timeoutInterval = 15
            let body: [String: Any] = ["prompt": prompt]
            req.httpBody = try JSONSerialization.data(withJSONObject: body)
            let (data, response) = try await URLSession.shared.data(for: req)
            guard (response as? HTTPURLResponse)?.statusCode == 200 else {
                showAlert("AI unavailable. Using default tasks.", type: .warning); return
            }
            let json = try JSONSerialization.jsonObject(with: data) as! [String: Any]
            let content = json["content"] as? String ?? ""
            let cleaned = content.trimmingCharacters(in: .whitespacesAndNewlines)
                .replacingOccurrences(of: "```json\n", with: "")
                .replacingOccurrences(of: "```", with: "")
            let tasks = try JSONDecoder().decode([TaskItem].self, from: Data(cleaned.utf8))
            petData.aiTasks = tasks.map { var t = $0; t.isAI = true; return t }
            petData.usingAITasks = true
            updateUI()
            await savePetData()
        } catch {
            showAlert("AI unavailable. Using default tasks.", type: .warning)
        }
    }

    // MARK: - XP & Age
    func gainXP(_ amt: Double) {
        guard amt.isFinite else { return }
        // Ensure experienceToNextLevel is always a positive finite number
        if !petData.experienceToNextLevel.isFinite || petData.experienceToNextLevel <= 0 {
            petData.experienceToNextLevel = 100
        }
        petData.experience = max(0, (petData.experience + amt).sanitized)
        if petData.experience >= petData.experienceToNextLevel {
            petData.level += 1
            petData.experience = max(0, (petData.experience - petData.experienceToNextLevel).sanitized)
            petData.experienceToNextLevel = floor(petData.experienceToNextLevel * 1.5)
            userData.coins += 50
            showAlert("⭐ Level Up! Now Level \(petData.level)! +50 coins!", type: .success)
        }
    }

    func checkAge() {
        let bond = petData.bond
        let newAge: String
        if bond >= 75 { newAge = "senior" }
        else if bond >= 50 { newAge = "adult" }
        else if bond >= 25 { newAge = "young" }
        else { newAge = "baby" }
        if newAge != petData.age {
            petData.age = newAge
            showAlert("🌱 Your pet grew into a \(petData.currentAgeLabel)!", type: .success)
        }
    }

    // MARK: - Stat Decay
    // Decay rates (per hour) designed for realistic feel:
    //   Fullness:  100 → 0 over ~8 hours  = 12.5/hr
    //   Energy:    100 → 0 over ~16 hours  = 6.25/hr
    //   Happiness: 100 → 0 over ~24 hours  = ~4.17/hr
    //   Health: only drops when other stats are critically low
    func updateStatsOverTime() {
        let now = Date().timeIntervalSince1970 * 1000
        guard petData.lastUpdated > 0, petData.lastUpdated <= now else {
            petData.lastUpdated = now; return
        }
        let rawHrs = (now - petData.lastUpdated) / 3_600_000
        guard rawHrs >= 0.05 else { return }
        // Cap at 72 hrs to prevent runaway values from corrupted timestamps
        let hrs = min(rawHrs, 72)

        // Fullness drains fully in ~8 hours
        petData.fullness  = max(0, petData.fullness  - hrs * 4.17).sanitized
        // Energy drains fully in ~16 hours
        petData.energy    = max(0, petData.energy    - hrs * 6.25).sanitized
        // Happiness drains fully in ~24 hours
        petData.happiness = max(0, petData.happiness - hrs * (100.0 / 24.0)).sanitized

        // Health only degrades when stats hit critical levels
        if petData.fullness < 10 {
            petData.health = max(0, petData.health - hrs * 8).sanitized
        } else if petData.fullness < 25 {
            petData.health = max(0, petData.health - hrs * 2).sanitized
        }
        if petData.energy < 10 {
            petData.health = max(0, petData.health - hrs * 4).sanitized
        }
        if petData.happiness < 15 {
            petData.health = max(0, petData.health - hrs * 1).sanitized
        }

        petData.lastUpdated = now
        checkAndResetDailyTasks()
        checkMonthlyBudgetReset()
    }

    // MARK: - Monthly Budget Reset
    func checkMonthlyBudgetReset() {
        let now = Date().timeIntervalSince1970 * 1000
        let lastReset = userData.costTracking.lastMonthReset
        guard lastReset > 0, lastReset.isFinite else {
            userData.costTracking.lastMonthReset = now
            return
        }
        // Check if a calendar month boundary has been crossed
        let lastDate = Date(timeIntervalSince1970: lastReset / 1000)
        let nowDate  = Date(timeIntervalSince1970: now / 1000)
        let cal = Calendar.current
        let lastMonth = cal.component(.month, from: lastDate)
        let nowMonth  = cal.component(.month, from: nowDate)
        let lastYear  = cal.component(.year,  from: lastDate)
        let nowYear   = cal.component(.year,  from: nowDate)
        if nowYear > lastYear || (nowYear == lastYear && nowMonth > lastMonth) {
            userData.costTracking.budgetRemaining = userData.costTracking.monthlyBudget
            userData.costTracking.foodSpent = 0
            userData.costTracking.vetSpent  = 0
            userData.costTracking.toySpent  = 0
            userData.costTracking.totalSpent = 0
            userData.costTracking.transactions = []
            userData.costTracking.lastMonthReset = now
        }
    }

    // MARK: - Helpers
    private func ensureCT() {
        // Only reset to defaults if this is a brand new user with nothing tracked yet
        let ct = userData.costTracking
        if ct.monthlyBudget <= 0 {
            userData.costTracking.monthlyBudget = 500
            userData.costTracking.budgetRemaining = 500
        }
    }

    private func spend(_ amount: Int, category: String) {
        userData.coins -= amount
        userData.costTracking.totalSpent += amount
        userData.costTracking.budgetRemaining -= amount
        let itemName: String
        switch category {
        case "food": userData.costTracking.foodSpent += amount; itemName = "Pet Food"
        case "vet":  userData.costTracking.vetSpent  += amount; itemName = "Veterinary Health Check"
        case "toy":  userData.costTracking.toySpent  += amount; itemName = "Pet Toy"
        default:     itemName = category.capitalized
        }
        userData.costTracking.transactions.append(
            Transaction(category: category, amount: amount,
                        date: Date().timeIntervalSince1970 * 1000, item: itemName)
        )
    }

    func showAlert(_ message: String, type: AlertType) {
        alert = AlertData(message: message, type: type)
    }

    private func updateUI() {
        // triggers SwiftUI re-render via @Published petData / userData
        objectWillChange.send()
    }
}
