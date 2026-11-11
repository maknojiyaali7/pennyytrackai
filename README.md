# 📱 PennyTrack AI (`pennyytrackai`)

> **AI-Powered Personal Finance, Express Expense Tracking, Budget Analytics & Friend Split Manager.**

---

## ✨ Features

- ⚡ **3-Second Express Expense Entry**: One-tap preset amount chips (`+₹100`, `+₹500`, `+₹1000`) and visual category emoji chips for zero-friction tracking.
- 🤝 **Money Given & Taken (Friend Debt Manager)**: Beginner-friendly 2-tab view (*To Receive* vs *To Pay*) with 1-tap **"Mark Paid"** debt settlement buttons.
- 📊 **Smart Category Budgets & Visual Alerts**: Monthly category budget progress bars with color-coded spending alerts (**Green <75%**, **Orange 75–99%**, **Red 100%+ Exceeded**).
- 🎯 **Savings Goals Trackers**: Interactive completion rings for Emergency Fund, Vacation, or Tech Purchases.
- 🧾 **AI Receipt OCR Scanner**: Capture or pick receipt bill photos (Camera & Gallery) to automatically parse merchant names, total amounts, and dates.
- 🎨 **Theme Toggle (Light & Dark Mode)**: High-contrast typography (`GoogleFonts.inter`) with 1-tap light/dark mode switching.
- 🔒 **100% Private & Offline**: Encrypted local SQLite persistence (`MyDatabase`) — zero mandatory bank logins, works offline.
- 💳 **Floating Glass Navigation Bar**: Curved bottom navigation bar with an elevated gradient **"+ Add"** button.

---

## 🏗️ Architecture & Project Structure

PennyTrack AI follows a **Feature-First Clean Architecture** with the **Repository Pattern** and **Unidirectional Reactive State Management**:

```text
lib/
├── core/                   # Cross-cutting constants, theme & reactive state
│   ├── constants/          # Colors, currency, date & category guidelines
│   └── state/              # Global reactive State Notifiers (TransactionsState, DebtsState)
├── data/                   # Data layer abstractions & SQLite persistence (MyDatabase, TransactionRepository)
└── features/               # Feature-First Modular Structure
    ├── add_transaction/    # 3-Second Express Entry Form
    ├── budgets/            # Category Monthly Budgets & Savings Goals Dashboard
    ├── debts/              # Friends "Money Given & Taken" Manager
    ├── home/               # Financial Dashboard, Hero Balance & Spending Visualizer
    ├── onboarding/         # Interactive Welcome Carousel
    ├── receipts/           # Receipt OCR Scanner Modal Sheet
    ├── splash/             # Animated Splash Screen
    └── transactions/       # Searchable & Filterable Transaction History
```

---

## 🚀 Getting Started

### Prerequisites

- **Flutter SDK**: `>= 3.8.0`
- **Dart SDK**: `>= 3.8.0`

### Installation & Run

1. **Clone the Repository**:
   ```bash
   git clone https://github.com/your-username/pennyytrackai.git
   cd pennyytrackai
   ```

2. **Install Dependencies**:
   ```bash
   flutter pub get
   ```

3. **Run Static Analysis & Tests**:
   ```bash
   flutter analyze
   flutter test
   ```

4. **Launch Application**:
   ```bash
   flutter run
   ```

---

## 🛠️ Tech Stack & Key Packages

- **UI Framework**: Flutter (Material Design 3, GoogleFonts Inter)
- **State Management**: Reactive `ValueNotifier` & `InheritedNotifier` (`TransactionsProvider`, `DebtsProvider`)
- **Database / Local Persistence**: SQLite (`sqflite`, `path_provider`)
- **Media & Hardware**: `image_picker` (Camera & Gallery Receipt capture)
- **Utilities**: `intl`, `uuid`, `share_plus`

---

## 📄 License

Distributed under the MIT License. See `LICENSE` for more information.
