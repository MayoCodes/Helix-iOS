import Foundation
import SwiftUI

// MARK: - Pet Data
struct PetData: Codable {
    var name: String = "Pet"
    var type: String = "b"
    var age: String = "baby"           // older docs may not have this
    var level: Int = 1
    var experience: Double = 0
    var experienceToNextLevel: Double = 100
    var health: Double = 100
    var happiness: Double = 100
    var fullness: Double = 100
    var energy: Double = 100
    var bond: Double = 0
    var tasksCompleted: [String: Bool] = [:]
    var aiTasks: [TaskItem] = []       // older docs may not have this
    var usingAITasks: Bool = false
    var lastTaskReset: Double = Date().timeIntervalSince1970 * 1000
    var adoptionDate: Double = Date().timeIntervalSince1970 * 1000
    var lastUpdated: Double = Date().timeIntervalSince1970 * 1000
    var personality: String = ""

    enum CodingKeys: String, CodingKey {
        case name, type, age, level, experience, experienceToNextLevel
        case health, happiness, fullness, energy, bond
        case tasksCompleted, aiTasks, usingAITasks
        case lastTaskReset, adoptionDate, lastUpdated, personality
    }

    // Default init so PetData() still works everywhere
    init() {}

    // Custom decoder: every field uses decodeIfPresent so missing keys
    // in older Firestore docs fall back to the default values above.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        name                  = try c.decodeIfPresent(String.self,         forKey: .name)                  ?? "Pet"
        type                  = try c.decodeIfPresent(String.self,         forKey: .type)                  ?? "b"
        age                   = try c.decodeIfPresent(String.self,         forKey: .age)                   ?? "baby"
        level                 = try c.decodeIfPresent(Int.self,            forKey: .level)                 ?? 1
        experience            = try c.decodeIfPresent(Double.self,         forKey: .experience)            ?? 0
        experienceToNextLevel = try c.decodeIfPresent(Double.self,         forKey: .experienceToNextLevel) ?? 100
        health                = try c.decodeIfPresent(Double.self,         forKey: .health)                ?? 100
        happiness             = try c.decodeIfPresent(Double.self,         forKey: .happiness)             ?? 100
        fullness              = try c.decodeIfPresent(Double.self,         forKey: .fullness)              ?? 100
        energy                = try c.decodeIfPresent(Double.self,         forKey: .energy)                ?? 100
        bond                  = try c.decodeIfPresent(Double.self,         forKey: .bond)                  ?? 0
        tasksCompleted        = try c.decodeIfPresent([String: Bool].self, forKey: .tasksCompleted)        ?? [:]
        aiTasks               = try c.decodeIfPresent([TaskItem].self,     forKey: .aiTasks)               ?? []
        usingAITasks          = try c.decodeIfPresent(Bool.self,           forKey: .usingAITasks)          ?? false
        let now               = Date().timeIntervalSince1970 * 1000
        lastTaskReset         = try c.decodeIfPresent(Double.self,         forKey: .lastTaskReset)         ?? now
        adoptionDate          = try c.decodeIfPresent(Double.self,         forKey: .adoptionDate)          ?? now
        lastUpdated           = try c.decodeIfPresent(Double.self,         forKey: .lastUpdated)           ?? now
        personality           = try c.decodeIfPresent(String.self,         forKey: .personality)           ?? ""
    }

    var moodEmoji: String {
        if health < 30 { return "🤒" }
        if energy < 25 { return "😴" }
        if fullness < 25 { return "🍽️" }
        if happiness < 35 { return "😢" }
        if energy > 80 && happiness > 80 && fullness > 70 { return "🤩" }
        if happiness >= 70 && fullness >= 60 && energy >= 50 { return "😊" }
        return "😐"
    }

    var speechBubbleText: String {
        let pools: [String: [String]] = [
            "🤒": ["I don't feel good… can we visit the vet?", "My tummy hurts… 🤒", "I need a health check soon!", "Not feeling my best today…"],
            "😴": ["So sleepy… I need a nap 😴", "Can we rest for a bit?", "Running on empty… zzz", "I'm exhausted, let me sleep!"],
            "🍽️": ["I'm hungry! Feed me please 🍽️", "My tummy is growling…", "Can I have a snack?", "So hungry I could eat anything!"],
            "😢": ["I'm feeling a little lonely…", "Play with me? I'm bored 😢", "I could use some cuddles right now", "Missing you! Come hang out with me"],
            "🤩": ["Best day EVER! Let's do something! 🤩", "I feel amazing right now!", "Full of energy — let's play!", "On top of the world today! ⭐"],
            "😊": ["Feeling great today! 😊", "Life is good when I'm with you!", "Happy and healthy — thanks to you!", "Today's a good day 🌟"],
            "😐": ["Just hanging around…", "Could be better, could be worse!", "Feeling pretty okay today", "Nothing exciting going on…"]
        ]
        let pool = pools[moodEmoji] ?? pools["😊"]!
        return pool.randomElement()!
    }

    var currentAgeLabel: String {
        if bond >= 75 { return "Senior" }
        if bond >= 50 { return "Adult" }
        if bond >= 25 { return "Young" }
        return "Baby"
    }
}

// MARK: - User Data
struct UserData: Codable {
    var coins: Int = 500
    var costTracking: CostTracking = CostTracking()
}

struct CostTracking: Codable {
    var totalSpent: Int = 0
    var foodSpent: Int = 0
    var vetSpent: Int = 0
    var toySpent: Int = 0
    var monthlyBudget: Int = 500
    var budgetRemaining: Int = 500
    var transactions: [Transaction] = []
    var lastMonthReset: Double = Date().timeIntervalSince1970 * 1000
}

struct Transaction: Codable, Identifiable {
    var id: String = UUID().uuidString
    var category: String
    var amount: Int
    var date: Double
    var item: String = ""

    init(category: String, amount: Int, date: Double, item: String = "") {
        self.id = UUID().uuidString
        self.category = category
        self.amount = amount
        self.date = date
        self.item = item
    }
}

// MARK: - Task
struct TaskItem: Codable, Identifiable {
    var id: String
    var name: String
    var duration: String
    var coins: Int
    var bond: Int
    var isAI: Bool = false   // older AI tasks saved without this field

    enum CodingKeys: String, CodingKey {
        case id, name, duration, coins, bond, isAI
    }

    init(id: String, name: String, duration: String, coins: Int, bond: Int, isAI: Bool = false) {
        self.id = id; self.name = name; self.duration = duration
        self.coins = coins; self.bond = bond; self.isAI = isAI
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id       = try c.decode(String.self, forKey: .id)
        name     = try c.decode(String.self, forKey: .name)
        duration = try c.decode(String.self, forKey: .duration)
        coins    = try c.decode(Int.self,    forKey: .coins)
        bond     = try c.decode(Int.self,    forKey: .bond)
        isAI     = try c.decodeIfPresent(Bool.self, forKey: .isAI) ?? false
    }
}

// MARK: - Pet Traits Constant
struct PetSpecies {
    let name: String
    let traits: [String]
    let personalities: [String]
    let tasks: [TaskItem]
}

let PET_TRAITS: [String: PetSpecies] = [
    "a": PetSpecies(
        name: "Cat",
        traits: ["Independent", "Curious", "Intelligent"],
        personalities: [
            "Aloof and mysterious — you observe everything silently and share your thoughts only when it suits you.",
            "Chaotically curious — you knock things over, investigate everything, and act innocent afterward.",
            "Sleepy and gentle — you love naps, warm spots, and slow quiet moments with your owner.",
            "Sassy and opinionated — you always have something to say and rarely hold back."
        ],
        tasks: [
            TaskItem(id: "read",    name: "Read for 20 minutes",         duration: "20 min", coins: 10, bond: 20),
            TaskItem(id: "study",   name: "Study or learn something new", duration: "30 min", coins: 15, bond: 25),
            TaskItem(id: "journal", name: "Write in your journal",        duration: "10 min", coins: 8,  bond: 15)
        ]
    ),
    "b": PetSpecies(
        name: "Dog",
        traits: ["Loyal", "Energetic", "Social"],
        personalities: [
            "Enthusiastic golden retriever energy — everything is the best thing ever and you love everyone unconditionally.",
            "Wise old dog — calm, patient, and thoughtful, with a deep loyalty to your owner.",
            "Goofy and clumsy — you mean well but constantly trip over yourself, and it's endearing.",
            "Brave guardian — protective, alert, and serious, but soft as a pillow around your owner."
        ],
        tasks: [
            TaskItem(id: "walk",    name: "Go for a walk or run",         duration: "20 min", coins: 10, bond: 20),
            TaskItem(id: "workout", name: "Do a workout",                  duration: "30 min", coins: 15, bond: 25),
            TaskItem(id: "stretch", name: "Stretch or do yoga",            duration: "10 min", coins: 8,  bond: 15)
        ]
    ),
    "c": PetSpecies(
        name: "Bird",
        traits: ["Social", "Intelligent", "Vocal"],
        personalities: [
            "Chatterbox — you never stop talking, always have a comment, and love being the center of attention.",
            "Dramatic diva — everything is either wonderful or a complete catastrophe, no in between.",
            "Sharp and witty — you pick up on things quickly and love showing off how clever you are.",
            "Sweet and sensitive — you notice everyone's feelings and always try to cheer them up."
        ],
        tasks: [
            TaskItem(id: "friend",  name: "Text or call a friend",        duration: "10 min", coins: 8,  bond: 15),
            TaskItem(id: "hangout", name: "Spend time with someone",       duration: "30 min", coins: 15, bond: 25),
            TaskItem(id: "share",   name: "Share something about your day",duration: "5 min",  coins: 10, bond: 20)
        ]
    )
]

func randomPersonality(for type: String) -> String {
    PET_TRAITS[type]?.personalities.randomElement() ?? ""
}

// MARK: - Alert Type
enum AlertType {
    case info, success, error, warning

    var emoji: String {
        switch self {
        case .info: return "ℹ️"
        case .success: return "🎉"
        case .error: return "❌"
        case .warning: return "⚠️"
        }
    }
}

struct AlertData: Identifiable {
    let id = UUID()
    let message: String
    let type: AlertType
}

// MARK: - Colors
extension Color {
    static let teal = Color(red: 0.286, green: 0.651, blue: 0.651)        // #49a6a6
    static let tealDark = Color(red: 0.176, green: 0.478, blue: 0.478)    // #2d7a7a
    static let tealLight = Color(red: 0.498, green: 0.808, blue: 0.808)   // #7fcece
    static let helixYellow = Color(red: 0.957, green: 0.769, blue: 0.188) // #f4c430
    static let helixRed = Color(red: 0.878, green: 0.322, blue: 0.322)    // #e05252
    static let helixGreen = Color(red: 0.298, green: 0.686, blue: 0.314)  // #4caf50
    static let glass = Color(red: 0.031, green: 0.110, blue: 0.110).opacity(0.65)
    static let background = Color(red: 0.027, green: 0.094, blue: 0.094)  // #071818
}

// MARK: - Double NaN/Inf Safety
extension Double {
    /// Returns 0 if the value is NaN or infinite, otherwise returns self.
    var sanitized: Double { isFinite ? self : 0 }
}

// MARK: - PetData stat sanitizer
extension PetData {
    mutating func sanitizeStats() {
        health    = max(0, min(100, health.sanitized))
        happiness = max(0, min(100, happiness.sanitized))
        fullness  = max(0, min(100, fullness.sanitized))
        energy    = max(0, min(100, energy.sanitized))
        bond      = max(0, min(100, bond.sanitized))
        experience = max(0, experience.sanitized)
        experienceToNextLevel = experienceToNextLevel.sanitized > 0 ? experienceToNextLevel.sanitized : 100
        let now = Date().timeIntervalSince1970 * 1000
        if !lastUpdated.isFinite || lastUpdated <= 0 { lastUpdated = now }
        if !adoptionDate.isFinite || adoptionDate <= 0 { adoptionDate = now }
        if !lastTaskReset.isFinite || lastTaskReset <= 0 { lastTaskReset = now }
    }
}
// MARK: - UserData / CostTracking sanitizer
extension CostTracking {
    mutating func sanitize() {
        let now = Date().timeIntervalSince1970 * 1000
        if totalSpent < 0 { totalSpent = 0 }
        if foodSpent  < 0 { foodSpent  = 0 }
        if vetSpent   < 0 { vetSpent   = 0 }
        if toySpent   < 0 { toySpent   = 0 }
        if monthlyBudget <= 0 { monthlyBudget = 500 }
        if budgetRemaining > monthlyBudget { budgetRemaining = monthlyBudget }
        if !lastMonthReset.isFinite || lastMonthReset <= 0 { lastMonthReset = now }
        // Remove any transactions with NaN dates
        transactions = transactions.filter { $0.amount >= 0 && $0.date.isFinite }
    }
}
