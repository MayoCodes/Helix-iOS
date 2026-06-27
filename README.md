# 🐾 Helix — AR Virtual Pet Companion

A native **iOS** application built with **SwiftUI** and **RealityKit** that lets you adopt a virtual pet, place it in your real world using **Augmented Reality**, care for it, complete tasks, chat with it, and watch it grow over time.

---

## 📑 Table of Contents

- [About](#about)
- [Screenshots](#screenshots)
- [Features](#features)
- [Tech Stack](#tech-stack)
- [Libraries & Frameworks](#libraries--frameworks)
- [Architecture](#architecture)
- [Project Structure](#project-structure)
- [Authentication](#authentication)
- [AR & 3D Models](#ar--3d-models)
- [Game Mechanics](#game-mechanics)
- [AI Integration](#ai-integration)
- [Data Model](#data-model)
- [Firebase Firestore Schema](#firebase-firestore-schema)
- [Installation & Setup](#installation--setup)
- [Configuration](#configuration)
- [How to Use](#how-to-use)
- [License](#license)

---

## About

Helix is a virtual pet app that combines **gamification**, **augmented reality**, and **AI-powered chat** into a single experience. You adopt a pet (Cat, Dog, or Bird), place it on your floor or desk in AR, and take care of it by feeding, playing, resting, and completing real-world daily tasks. The pet reacts to your care (or neglect) over time — stats decay while you're away, your pet levels up and ages, and you manage an in-app budget. Your pet can even talk to you via an AI chatbot that stays in character.

---

## Features

| Feature | Description |
|---|---|
| **AR Pet Placement** | Place your pet on real-world horizontal surfaces using RealityKit + ARKit plane detection. |
| **3 Pet Species** | Choose from Cat, Dog, or Bird — each with unique traits, personalities, and default tasks. |
| **Pet Stats** | Health, Happiness, Fullness, Energy, and Bond — all decay over time when you're away. |
| **Care Actions** | Feed, Play, Rest, and Health Check — each costs coins and affects different stats. |
| **Daily Tasks** | Pre-built tasks per species + AI-generated personalized daily tasks. |
| **Task Timers** | Countdown timers with animated progress rings for timed tasks. |
| **XP & Leveling** | Earn XP from actions; level up with increasing XP thresholds and coin rewards. |
| **Pet Aging** | Pets age through Baby → Young → Adult → Senior as bond increases. |
| **AI Pet Chat** | Chat with your pet — it responds in character, influenced by its personality and mood. |
| **In-App Budget** | Monthly budget system tracking Food, Vet, and Toy spending with auto-reset. |
| **Multi-Pet Support** | Adopt multiple pets and switch between them via the sidebar. |
| **Google Sign-In** | Sign in with email/password or Google OAuth. |
| **Cloud Sync** | All data persists in Firebase Firestore and syncs across devices. |
| **Dark Glassmorphism UI** | Custom teal/dark theme with frosted glass panels and spring animations. |

---

## Tech Stack

| Layer | Technology |
|---|---|
| **Language** | Swift 5.9+ |
| **UI Framework** | SwiftUI |
| **AR Framework** | RealityKit + ARKit (ARWorldTrackingConfiguration) |
| **3D File Format** | Reality Composer (.reality files) |
| **Backend / Auth** | Firebase Auth, Firebase Firestore |
| **Google Sign-In** | GoogleSignIn SDK |
| **AI / LLM Proxy** | Cloudflare Worker → Groq API (LLaMA 3) |
| **Platform** | iOS 17+ (iPhone) |
| **IDE** | Xcode |

---

## Libraries & Frameworks

### 🔧 Apple Frameworks (Built-in)

| Framework | Usage |
|---|---|
| **SwiftUI** | Declarative UI for all views — auth, setup, AR overlay, care panels, tasks, chat, alerts, and navigation. |
| **RealityKit** | Renders 3D pet models in the AR scene. Handles entity loading, animation playback, materials, and scene management. |
| **ARKit** | Powers `ARWorldTrackingConfiguration` with horizontal plane detection for placing pets on real surfaces. Includes `ARCoachingOverlayView` to guide users. |
| **RealityComposer** | Used to author the `.reality` 3D model files (`pet.reality`, `cat.reality`, `bird.reality`) containing rigged pet models with built-in animations. |
| **Combine** | Used via `@Published` and `ObservableObject` for reactive state management in `FirebaseManager`. |
| **UIKit** | Bridged via `UIViewRepresentable` to embed the `ARView` (RealityKit) inside SwiftUI. Also used for `UILabel` hint overlays in AR. |
| **Foundation** | Standard library utilities — `Timer`, `Date`, `JSONSerialization`, `URLSession`, async/await networking. |
| **UIKit (UIApplication)** | Access to `rootViewController` for Google Sign-In presentation and window scene management. |

### 🔥 Firebase SDK

| Module | Usage |
|---|---|
| **FirebaseAuth** | Email/password sign-up, sign-in, sign-out, and auth state listener (`addStateDidChangeListener`). |
| **FirebaseFirestore** | Cloud Firestore for storing user data (`users/{uid}`) and pet data (`users/{uid}/pets/{petId}`). Real-time sync across sessions. |
| **FirebaseCore** | App initialization via `FirebaseApp.configure()`. Reads `GoogleService-Info.plist`. |
| **GoogleSignIn** | OAuth 2.0 flow — `GIDSignIn.sharedInstance.signIn(withPresenting:)` to get Google ID token and access token, then creates a Firebase credential. |

### 🤖 AI / LLM Integration

| Component | Details |
|---|---|
| **Cloudflare Worker** | Deployed at `https://helix-groq.helixfbla.workers.dev/` — acts as a secure proxy. The API key is never exposed in the app. Validates requests via `X-App-Bundle` header. |
| **Groq API** | The Cloudflare Worker forwards requests to Groq's hosted LLaMA 3 model for fast inference. |
| **Used for** | 1) Generating 3 personalized daily tasks based on pet species, name, and theme. 2) AI pet chat — system prompt includes pet name, species, personality, stats, and mood. Chat history is sent for multi-turn context. |

### 📐 Design & UI

| Pattern | Details |
|---|---|
| **Glassmorphism** | `.ultraThinMaterial` backgrounds with `Color.white.opacity()` overlays and subtle borders. |
| **Custom Color Palette** | Teal primary (`#49a6a6`), yellow accent (`#f4c430`), red/green status colors — all defined as `Color` extensions. |
| **Spring Animations** | Used extensively for panel appearances, button presses, stat changes, and alert popups. |
| **Custom Alert System** | `AlertOverlayView` with success/error/warning/info variants, animated scale-in, and auto-dismiss. |
| **Loading Overlay** | `LoadingOverlayView` with a spinning gradient ring and message text. |
| **Monospaced Typography** | Used for stats, timers, and numeric displays for consistent alignment. |

---

## Architecture

```
┌─────────────────────────────────────────────────┐
│                   HelixApp                       │
│              (@main Entry Point)                 │
└──────────────────────┬──────────────────────────┘
                       │
                       ▼
              ┌────────────────┐
              │   RootView     │
              │ (Auth Routing) │
              └───────┬────────┘
                      │
        ┌─────────────┼──────────────┐
        ▼             ▼              ▼
   ┌─────────┐  ┌──────────┐  ┌───────────┐
   │AuthView │  │PetSetup  │  │ ARGameView│
   │(Login/  │  │View      │  │(Main Hub) │
   │ Signup) │  │(Onboard) │  │           │
   └─────────┘  └──────────┘  └─────┬─────┘
                                     │
                    ┌────────────────┼────────────────┐
                    ▼                ▼                ▼
             ┌────────────┐  ┌────────────┐  ┌────────────┐
             │ CarePanel  │  │ TasksPanel │  │  ChatView  │
             │ (Feed/Play │  │ (AI Tasks  │  │ (AI Pet    │
             │  /Rest/Vet)│  │  + Timer)  │  │  Chat)     │
             └────────────┘  └────────────┘  └────────────┘

              ┌──────────────────────────────────────┐
              │         FirebaseManager               │
              │  (Singleton, ObservableObject)         │
              │  - Auth state, user data, pet data    │
              │  - Firestore read/write               │
              │  - Game logic (XP, decay, spending)   │
              │  - AI task generation                  │
              └──────────────────────────────────────┘
```

**Pattern:** Single `FirebaseManager` singleton acts as the ViewModel/Service layer, injected via `@EnvironmentObject` into all views.

---

## Project Structure

```
helix/
├── HelixApp.swift              # App entry point, RootView with auth routing
├── FirebaseManager.swift       # Core manager — auth, Firestore, game logic, AI
├── GameModels.swift            # Data models (PetData, UserData, TaskItem, etc.)
├── AuthView.swift              # Splash screen, login, signup, Google sign-in
├── PetSetupView.swift          # New pet creation (type + name selection)
├── ARGameView.swift            # Main hub — AR view, HUD, care/tasks/chat panels
├── CarePanelView.swift         # Care action buttons + budget tracker
├── TasksPanelView.swift        # Task list with AI generation + countdown timers
├── SidebarNavView.swift        # Left sidebar navigation
├── StatBoardView.swift         # Stat bar component (legacy, now in ARGameView)
├── AlertOverlayView.swift      # Custom alert, loading overlay, panel container
├── GoogleService-Info.plist    # Firebase project configuration
├── Info.plist                  # App metadata
├── Assets.xcassets/            # App icons, logo, images
│   ├── AppIcon.appiconset/
│   ├── logo.imageset/
│   └── googy.imageset/
├── pet.reality                 # 3D Dog model (Reality Composer)
├── cat.reality                 # 3D Cat model (Reality Composer)
└── bird.reality                # 3D Bird model (Reality Composer)
```

---

## Authentication

Helix supports two sign-in methods:

1. **Email/Password** — Standard Firebase Auth with `signIn(withEmail:password:)` and `createUser(withEmail:password:)`. Display name is set via `createProfileChangeRequest`.

2. **Google Sign-In** — Uses the GoogleSignIn SDK to obtain an OAuth credential, then authenticates with Firebase via `GoogleAuthProvider.credential(withIDToken:accessToken:)`.

**Auth flow:**
```
App Launch → Auth State Listener fires
  → Not logged in  → AuthView (Splash → Login/Signup)
  → Logged in, no pets → PetSetupView
  → Logged in, has pets → ARGameView (main hub)
```

---

## AR & 3D Models

### RealityKit + ARKit Integration

The AR experience is built with:

- **`HelixARView`** — Custom `ARView` subclass that manages the AR session, pet placement, and animations.
- **`ARWorldTrackingConfiguration`** — Enables horizontal plane detection so users can scan their floor/desk.
- **`ARCoachingOverlayView`** — Apple's built-in coaching overlay guides users to scan surfaces before placement.
- **Tap-to-place** — A `UITapGestureRecognizer` raycasts from the tap point onto detected planes to place the pet.

### 3D Models

| File | Species | Notes |
|---|---|---|
| `pet.reality` | Dog (default) | Loaded for type "b" |
| `cat.reality` | Cat | Loaded for type "a" |
| `bird.reality` | Bird | Loaded for type "c" |

Models are authored in **Reality Composer** and exported as `.reality` files. They are loaded at runtime via `Entity.load(named:in:.main)`. Each model is scaled to an appropriate size and all available animations are played on a loop.

**Fallback:** If a model fails to load, a teal-colored sphere is rendered as a placeholder.

### Animation System

- Models with built-in animations have all animations played simultaneously on repeat.
- Models without animations get an auto-generated `bob` animation (gentle up-and-down movement).
- Animations propagate recursively through child entities.

---

## Game Mechanics

### Pet Stats

| Stat | Decay Rate | Full Drain Time | Critical Threshold |
|---|---|---|---|
| **Fullness** | 4.17/hr | ~8 hours | < 25 → health degrades |
| **Energy** | 6.25/hr | ~16 hours | < 10 → health degrades fast |
| **Happiness** | ~4.17/hr | ~24 hours | < 15 → health degrades |
| **Health** | Only when other stats are critical | — | < 30 → sick |
| **Bond** | No decay | — | Determines age bracket |

> Stats are calculated based on elapsed time since last update (capped at 72 hours).

### Care Actions

| Action | Cost | Effect |
|---|---|---|
| **Feed** | $2 | Fullness +33, Health +5, Happiness +10, XP +10 |
| **Play** | $2 | Happiness +33, Energy -15, Fullness -10, XP +15 |
| **Rest** | Free | Energy +40, Health +5, XP +5 |
| **Health Check** | $50 | Health → 100, XP +20 |

### XP & Leveling

- XP is earned from care actions and task completion.
- When `experience >= experienceToNextLevel`, the pet levels up:
  - Level +1
  - 50 bonus coins
  - `experienceToNextLevel` increases by 1.5×
- Each species has unique default tasks with different XP/bond rewards.

### Pet Aging

Bond level determines the pet's life stage:

| Bond | Age Label |
|---|---|
| 0 – 24 | Baby |
| 25 – 49 | Young |
| 50 – 74 | Adult |
| 75+ | Senior |

### Pet Species

| Code | Species | Traits | Default Tasks |
|---|---|---|---|
| `a` | Cat | Independent, Curious, Intelligent | Read, Study, Journal |
| `b` | Dog | Loyal, Energetic, Social | Walk, Workout, Stretch |
| `c` | Bird | Social, Intelligent, Vocal | Text a Friend, Hang Out, Share Your Day |

Each species has 4 unique personalities randomly assigned at creation.

### In-App Economy

- Users start with **500 coins**.
- Care actions and vet visits cost coins.
- Completing tasks and leveling up earn coins.
- A **monthly budget** ($500) tracks spending across Food, Vet, and Toy categories.
- Budget automatically resets on calendar month boundaries.
- Transaction history is logged in Firestore.

### Daily Tasks

- 3 tasks per day (default or AI-generated).
- Each task has a timer — tap to start, wait for countdown to complete.
- Tasks reset after 24 hours.
- Completing tasks awards coins and bond.

---

## AI Integration

### Cloudflare Worker Proxy

All AI calls go through a Cloudflare Worker at:
```
https://helix-groq.helixfbla.workers.dev/
```

The worker:
1. Validates the `X-App-Bundle` header to ensure requests come from the app.
2. Forwards the request to **Groq's API** (hosting LLaMA 3).
3. Returns the response to the app.

This keeps the API key server-side and out of the binary.

### AI Task Generation

- Sends a detailed prompt with pet name, species, and thematic examples.
- Returns a JSON array of 3 tasks with name, duration, coins, bond rewards.
- Tasks are tagged with `isAI: true` and stored in `petData.aiTasks`.

### AI Pet Chat

- System prompt includes: pet name, species, personality, all 5 stats, and mood emoji.
- Maintains recent chat history (last 6 messages) for multi-turn context.
- Pet stays in character — redirects off-topic questions playfully.
- Falls back to a random `speechBubbleText` if the API is unavailable.

---

## Data Model

### PetData

```swift
struct PetData {
    var name: String
    var type: String              // "a" = Cat, "b" = Dog, "c" = Bird
    var age: String               // "baby", "young", "adult", "senior"
    var level: Int
    var experience: Double
    var experienceToNextLevel: Double
    var health: Double            // 0–100
    var happiness: Double         // 0–100
    var fullness: Double          // 0–100
    var energy: Double            // 0–100
    var bond: Double              // 0–100
    var tasksCompleted: [String: Bool]
    var aiTasks: [TaskItem]
    var usingAITasks: Bool
    var lastTaskReset: Double     // Millisecond timestamp
    var adoptionDate: Double
    var lastUpdated: Double
    var personality: String
}
```

### UserData

```swift
struct UserData {
    var coins: Int
    var costTracking: CostTracking
}

struct CostTracking {
    var totalSpent: Int
    var foodSpent: Int
    var vetSpent: Int
    var toySpent: Int
    var monthlyBudget: Int        // Default: 500
    var budgetRemaining: Int
    var transactions: [Transaction]
    var lastMonthReset: Double
}
```

### TaskItem

```swift
struct TaskItem {
    var id: String
    var name: String
    var duration: String          // e.g. "20 min"
    var coins: Int
    var bond: Int
    var isAI: Bool                // true if AI-generated
}
```

---

## Firebase Firestore Schema

```
users/
  {uid}/
    ├── currentPetId: String
    ├── userData: {
    │     coins: Int,
    │     costTracking: { ... }
    │   }
    └── pets/
          {petId}/
            ├── name: String
            ├── type: String
            ├── age: String
            ├── level: Int
            ├── experience: Double
            ├── health/happiness/fullness/energy/bond: Double
            ├── tasksCompleted: { taskId: Bool }
            ├── aiTasks: [TaskItem]
            ├── personality: String
            ├── adoptionDate/lastUpdated/lastTaskReset: Double
            └── ...
```

---

## Installation & Setup

### Prerequisites

- **Xcode 15+**
- **iOS 17+** deployment target
- **Apple Developer Account** (for RealityKit / AR features)
- **Firebase Project** with Auth and Firestore enabled
- **Google Cloud** project with Google Sign-In OAuth credentials

### Steps

1. **Clone the repository:**
   ```bash
   git clone <repo-url>
   cd helix
   ```

2. **Install dependencies:**
   - Add Firebase iOS SDK via Swift Package Manager:
     ```
     https://github.com/firebase/firebase-ios-sdk.git
     ```
   - Add GoogleSignIn via Swift Package Manager:
     ```
     https://github.com/google/GoogleSignIn.git
     ```

3. **Configure Firebase:**
   - Download `GoogleService-Info.plist` from your Firebase Console.
   - Replace the existing `GoogleService-Info.plist` in the project.

4. **Set up Cloudflare Worker** (for AI features):
   - Deploy a Cloudflare Worker that proxies requests to the Groq API.
   - Update the `aiProxyURL` in `FirebaseManager.swift` if needed.

5. **Build & Run:**
   - Open the `.xcodeproj` in Xcode.
   - Select a physical iOS device (AR requires a real camera).
   - Build and run.

> **Note:** The AR experience requires a physical device with an A12+ chip or later. AR does not work in the iOS Simulator.

---

## Configuration

| Setting | Location | Description |
|---|---|---|
| `aiProxyURL` | `FirebaseManager.swift` L341 | Cloudflare Worker endpoint URL |
| `GoogleService-Info.plist` | Project root | Firebase project config |
| Monthly budget default | `GameModels.swift` | `$500` (configured in `CostTracking`) |
| Starting coins | `GameModels.swift` | `500` coins |
| Stat decay rates | `FirebaseManager.swift` | Fullness, Energy, Happiness per-hour rates |
| Pet model scale | `ARGameView.swift` | `targetSize` per species in `placePet()` |

---

## How to Use

1. **Sign up** with email/password or Google.
2. **Choose a pet** — Cat (easy care), Dog (high activity), or Bird (social routine).
3. **Name your pet** and confirm.
4. **Place your pet in AR** — scan a flat surface, then tap to place.
5. **Care for your pet** — open the Care panel to Feed ($2), Play ($2), Rest (free), or Vet Check ($50).
6. **Complete daily tasks** — tap a task to start the timer. Earn coins and bond when it completes.
7. **Generate AI tasks** — tap "Generate AI Tasks" for personalized daily activities.
8. **Chat with your pet** — tap the speech bubble to open a conversation. Your pet responds in character based on its personality and mood.
9. **Watch your pet grow** — bond increases unlock age stages (Baby → Young → Adult → Senior). XP earns levels.
10. **Manage your budget** — track spending in the Care panel. Budget resets monthly.

---

## License

This project is for educational and personal use. All rights reserved.
