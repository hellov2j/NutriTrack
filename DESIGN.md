# NutriTrack AI — Design Document

> **Status:** Finalized  
> **Date:** 2026-03-16  
> **Author:** Brainstorming session  

---

## Understanding Summary

- **What:** A cross-platform (Android + iOS) calorie & nutrition tracker built with **Flutter** and **Firebase**
- **Why:** Help individuals track their diet and reach health/fitness goals with AI-powered assistance
- **Who:** Broad audience — beginners who want simplicity, and power users who want depth
- **How:** AI-powered food recognition (photo), natural language logging, meal suggestions, pattern insights, and a nutrition chatbot/coach — all powered by **Google Gemini**
- **Auth:** Email/Password + Google Sign-In + Apple Sign-In
- **Cloud sync:** Firebase (Firestore, Auth, Cloud Functions Gen 2, Storage)
- **Nutrition scope:** Calories + macros (protein, carbs, fats) + all vitamins & minerals
- **Monetization:** None for MVP — architected to support freemium/subscription later

---

## Assumptions

1. AI food recognition uses **Google Gemini Vision API** — not a custom-trained model
2. The AI chatbot/coach is powered by **Gemini** via Cloud Functions
3. **USDA FoodData Central** provides calorie/macro/vitamin/mineral data
4. **Offline usage is not a priority** for MVP — internet required for AI features
5. No special health data compliance (HIPAA/GDPR) needed for MVP
6. Solo developer / small team — maintenance should be kept simple
7. Gemini estimates are **cross-referenced with USDA** for accuracy
8. Users **confirm/edit** AI results before saving — AI is not blindly trusted

---

## Architecture

```
┌─────────────────────────────────────────────────┐
│                  Flutter App                     │
│  ┌──────────┐ ┌──────────┐ ┌──────────────────┐ │
│  │  Auth UI  │ │ Food Log │ │  AI Chat / Coach │ │
│  └────┬─────┘ └────┬─────┘ └────────┬─────────┘ │
│       │             │                │           │
│  ┌────┴─────────────┴────────────────┴────────┐  │
│  │          State Management (Riverpod)        │  │
│  └────┬─────────────┬────────────────┬────────┘  │
│       │             │                │           │
│  ┌────┴────┐  ┌─────┴─────┐  ┌──────┴────────┐  │
│  │ Auth    │  │ Firestore │  │ Cloud Funcs   │  │
│  │ Service │  │ Service   │  │ Service (AI)  │  │
│  └────┬────┘  └─────┬─────┘  └──────┬────────┘  │
└───────┼─────────────┼───────────────┼────────────┘
        │             │               │
   ┌────┴────┐  ┌─────┴─────┐  ┌─────┴──────────┐
   │Firebase │  │ Firestore │  │Cloud Functions │
   │  Auth   │  │    DB     │  │  (Gen 2)       │
   └─────────┘  └───────────┘  └─────┬──────────┘
                                     │
                        ┌────────────┼────────────┐
                        │            │            │
                   ┌────┴───┐ ┌─────┴────┐ ┌─────┴─────┐
                   │ Gemini │ │  USDA    │ │ Firebase  │
                   │  API   │ │ FoodData │ │  Storage  │
                   └────────┘ └──────────┘ └───────────┘
```

### Key Layers

- **UI Layer** — Flutter screens (auth, dashboard, food log, AI chat, insights)
- **State Management** — **Riverpod** for dependency injection and reactive state
- **Service Layer** — Abstracts Firebase Auth, Firestore, and Cloud Functions calls
- **Cloud Functions (Gen 2)** — Serverless backend that orchestrates Gemini API calls, nutrition lookups, and data processing
- **External APIs** — Gemini (AI), USDA FoodData Central (nutrition data), Firebase Storage (meal photos)

---

## Firestore Data Model

```
users/{userId}
├── displayName: string
├── email: string
├── photoUrl: string
├── createdAt: timestamp
├── goals/
│   ├── dailyCalories: number (e.g., 2000)
│   ├── dailyProtein: number (g)
│   ├── dailyCarbs: number (g)
│   ├── dailyFat: number (g)
│   └── updatedAt: timestamp
│
├── foodLogs/{logId}
│   ├── date: timestamp
│   ├── mealType: string (breakfast | lunch | dinner | snack)
│   ├── foodName: string
│   ├── servingSize: number
│   ├── servingUnit: string (g | ml | oz | cup | piece)
│   ├── imageUrl: string? (Firebase Storage ref)
│   ├── source: string (manual | photo_ai | text_ai | barcode)
│   ├── nutrition/
│   │   ├── calories: number
│   │   ├── protein: number
│   │   ├── carbs: number
│   │   ├── fat: number
│   │   ├── fiber: number
│   │   ├── sugar: number
│   │   ├── vitamins/
│   │   │   ├── vitaminA: number (mcg)
│   │   │   ├── vitaminC: number (mg)
│   │   │   ├── vitaminD: number (mcg)
│   │   │   ├── vitaminE: number (mg)
│   │   │   ├── vitaminK: number (mcg)
│   │   │   ├── vitaminB1: number (mg)
│   │   │   ├── vitaminB2: number (mg)
│   │   │   ├── vitaminB3: number (mg)
│   │   │   ├── vitaminB6: number (mg)
│   │   │   ├── vitaminB12: number (mcg)
│   │   │   └── folate: number (mcg)
│   │   └── minerals/
│   │       ├── calcium: number (mg)
│   │       ├── iron: number (mg)
│   │       ├── magnesium: number (mg)
│   │       ├── potassium: number (mg)
│   │       ├── sodium: number (mg)
│   │       ├── zinc: number (mg)
│   │       ├── phosphorus: number (mg)
│   │       └── selenium: number (mcg)
│   └── createdAt: timestamp
│
├── dailySummaries/{YYYY-MM-DD}
│   ├── totalCalories: number
│   ├── totalProtein: number
│   ├── totalCarbs: number
│   ├── totalFat: number
│   ├── vitaminTotals: map
│   ├── mineralTotals: map
│   └── goalProgress: number (%)
│
└── chatHistory/{chatId}
    ├── role: string (user | assistant)
    ├── message: string
    └── timestamp: timestamp
```

### Data Model Decisions

- **Subcollections** for food logs and chat history — scales infinitely without bloating the user document
- **Daily summaries are pre-computed** via Cloud Functions trigger — avoids expensive aggregation queries on dashboard load
- **Nutrition is embedded** in each food log — denormalized for fast reads; data doesn't change after logging
- **Source field** tracks entry method (photo AI, text AI, manual) — useful for analytics and accuracy improvements

---

## AI Features & Cloud Functions

### Cloud Functions Architecture

```
Cloud Functions (Gen 2 — Node.js/TypeScript)
│
├── analyzePhoto(imageUrl)
│   ├── Downloads image from Firebase Storage
│   ├── Sends to Gemini Vision API with prompt:
│   │   "Identify all food items, estimate portions and
│   │    return full nutrition (calories, macros, vitamins, minerals)"
│   ├── Cross-references results with USDA database for accuracy
│   └── Returns: list of FoodLogEntry objects
│
├── parseTextEntry(text)
│   ├── Sends natural language to Gemini with prompt:
│   │   "Parse this meal description into structured food items
│   │    with quantities and nutrition data"
│   ├── Cross-references with USDA database
│   └── Returns: list of FoodLogEntry objects
│
├── chatWithCoach(message, chatHistory, userContext)
│   ├── Builds context: user goals, recent intake, patterns
│   ├── Sends to Gemini with system prompt defining the coach persona
│   └── Returns: coach response string
│
├── generateInsights(userId)  ← triggered daily via Cloud Scheduler
│   ├── Reads last 7–30 days of food logs
│   ├── Sends to Gemini: "Analyze eating patterns, identify
│   │   trends, nutritional gaps, and provide actionable tips"
│   └── Writes insight to users/{userId}/insights/{date}
│
├── suggestMeals(userId)
│   ├── Reads user goals, preferences, recent intake
│   ├── Asks Gemini to suggest meals that fill nutritional gaps
│   └── Returns: list of meal suggestions with nutrition data
│
└── onFoodLogCreated(logId)  ← Firestore trigger
    ├── Updates dailySummaries/{date} with new totals
    └── Checks if user is near/over goals → sends notification
```

### AI Photo Recognition Flow

```
User takes photo → App uploads to Firebase Storage
    → App calls analyzePhoto Cloud Function
        → Gemini identifies foods with portions
        → Cross-ref with USDA for precise nutrition
    → App shows results for user to confirm/edit
    → User confirms → saved to Firestore
    → onFoodLogCreated trigger updates daily summary
```

### AI Design Decisions

- **Gemini + USDA cross-reference** — Gemini estimates, USDA validates. Accuracy (database) + flexibility (AI handles unknown foods)
- **User confirmation step** — AI results are always editable before saving. Builds trust and catches errors
- **Daily insights via Cloud Scheduler** — Background job, not on-demand. Keeps the UX snappy

---

## App Screens & Navigation

```
App Launch
│
├── Not Authenticated
│   ├── Welcome / Onboarding (3 slides)
│   ├── Sign In (Email/Password, Google, Apple)
│   └── Sign Up → Goal Setup Wizard
│       ├── Step 1: Basic info (age, weight, height, gender)
│       ├── Step 2: Goal (lose/maintain/gain weight)
│       └── Step 3: Activity level → auto-calculates daily targets
│
└── Authenticated → Bottom Navigation
    │
    ├── 🏠 Dashboard (Home)
    │   ├── Today's calorie ring (consumed vs goal)
    │   ├── Macro breakdown bar (protein / carbs / fat)
    │   ├── Vitamin & mineral progress (scrollable cards)
    │   ├── Recent meals list
    │   └── AI insight card (daily tip)
    │
    ├── ➕ Log Food (Center FAB button)
    │   ├── 📷 Scan Photo → AI analyzes → confirm/edit → save
    │   ├── 🎤 Type/Speak → NLP parse → confirm/edit → save
    │   ├── 🔍 Search Database → USDA lookup → select → save
    │   └── ✏️ Manual Entry → form input → save
    │
    ├── 📊 Insights
    │   ├── Weekly/Monthly calorie trends (charts)
    │   ├── Nutrient gaps heatmap (vitamins/minerals)
    │   ├── Meal pattern analysis
    │   └── AI-generated weekly report
    │
    ├── 🤖 AI Coach (Chat)
    │   ├── Conversational UI (chat bubbles)
    │   ├── Suggested quick questions
    │   ├── Context-aware (knows your goals & recent intake)
    │   └── Meal suggestion cards (inline)
    │
    └── 👤 Profile
        ├── Edit goals & body stats
        ├── Dietary preferences / allergies
        ├── Notification settings
        ├── Account management (sign out, delete account)
        └── Data export
```

---

## Flutter Package Structure

```
lib/
├── main.dart
├── app/
│   ├── app.dart                 (MaterialApp + router)
│   └── theme.dart               (colors, typography, dark mode)
├── features/
│   ├── auth/
│   │   ├── screens/             (sign_in, sign_up, onboarding)
│   │   ├── providers/           (auth_provider.dart)
│   │   └── services/            (auth_service.dart)
│   ├── dashboard/
│   │   ├── screens/             (dashboard_screen.dart)
│   │   ├── widgets/             (calorie_ring, macro_bar, nutrient_cards)
│   │   └── providers/
│   ├── food_log/
│   │   ├── screens/             (log_food, photo_capture, search)
│   │   ├── widgets/             (food_item_card, nutrition_table)
│   │   ├── providers/
│   │   └── services/            (food_log_service, ai_service)
│   ├── insights/
│   │   ├── screens/             (insights_screen.dart)
│   │   ├── widgets/             (trend_chart, nutrient_heatmap)
│   │   └── providers/
│   ├── ai_coach/
│   │   ├── screens/             (chat_screen.dart)
│   │   ├── widgets/             (chat_bubble, suggestion_card)
│   │   └── providers/
│   └── profile/
│       ├── screens/             (profile_screen, edit_goals)
│       └── providers/
├── core/
│   ├── models/                  (user, food_log, nutrition, insight)
│   ├── services/                (firestore_service, storage_service)
│   ├── utils/                   (formatters, validators, constants)
│   └── widgets/                 (shared components)
└── router/
    └── app_router.dart          (GoRouter configuration)
```

---

## Error Handling

| Scenario | Handling |
|----------|----------|
| AI photo recognition fails | Show "Couldn't identify food" → offer manual entry or retry |
| Gemini API timeout/error | Retry once → fallback to manual entry with graceful error |
| No internet | Disable AI features, allow manual entry → queue sync for later |
| USDA lookup returns no match | Use Gemini's estimate alone, flag as "AI-estimated" |
| User uploads non-food photo | Gemini returns "no food detected" → prompt to try again |
| Firebase Auth token expired | Silent refresh via SDK; if fails, redirect to sign-in |
| Cloud Function cold start | Loading skeleton, keep under 10s with min-instances=1 |

---

## Edge Cases

- **Multi-item meals** — Photo with multiple foods: AI returns a list, each editable separately
- **Homemade / mixed dishes** — AI asks clarifying questions or estimates from description
- **Duplicate logging** — Warn if same meal type + similar time exists for today
- **Timezone changes** — Daily summaries tied to user's local date, not UTC
- **Account deletion** — Cloud Function cascading delete for all subcollections

---

## Testing Strategy

| Layer | Tool | What to test |
|-------|------|-------------|
| **Unit tests** | `flutter_test` | Models, nutrition calculations, formatters |
| **Widget tests** | `flutter_test` | UI components render correctly, state changes |
| **Integration tests** | `integration_test` | Auth flow, food logging end-to-end |
| **Cloud Functions** | Jest + Firebase Emulator | AI orchestration, Firestore triggers, daily summaries |
| **AI accuracy** | Manual test suite | 50+ food photos benchmark, NLP parsing accuracy |

---

## Decision Log

| # | Decision | Alternatives Considered | Rationale |
|---|----------|------------------------|-----------|
| 1 | **Flutter** for cross-platform | React Native, KMP, Native | Single codebase, excellent UI performance, strong Firebase SDKs |
| 2 | **Firebase** as backend | Supabase, Custom backend, AWS Amplify | Fastest to MVP, native Flutter integration, real-time sync |
| 3 | **Approach A** (Firebase-centric) | Hybrid backend, Edge-first AI | Simplest architecture, least infrastructure, fastest to ship |
| 4 | **Gemini** as AI provider | OpenAI, Claude, local models | Same ecosystem (Google), strong vision capabilities |
| 5 | **Riverpod** for state management | Bloc, Provider, GetX | Modern, testable, compile-safe, no boilerplate |
| 6 | **GoRouter** for navigation | auto_route, Navigator 2.0 | Declarative, auth guards, deep linking support |
| 7 | **USDA FoodData Central** as nutrition DB | Nutritionix API, Open Food Facts | Free, comprehensive (vitamins + minerals), government maintained |
| 8 | **Feature-first** folder structure | Layer-first | Scales better, easier to navigate, self-contained features |
| 9 | **Denormalized nutrition** in food logs | Normalized with references | Fast reads, no joins, data doesn't change after logging |
| 10 | **Pre-computed daily summaries** | On-demand aggregation | Avoids expensive Firestore reads on dashboard load |
