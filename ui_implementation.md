# Flutter Web UI Specification & Design Document

This document outlines the visual structure, widgets, state management, and mock logic for the screenshot analysis and quizzing dashboard.

---

## 1. Design & Aesthetic Guidelines

### Harmonious Palette (Premium Dark Mode)
- **Background**: Deep Obsidian (`#121214`) for layout background, with Cards in Card Dark (`#1E1E24`).
- **Cyber Accent**: Glowing Purple (`#9D4EDD`) and Cyan (`#00B4D8`) gradients for visual boundaries, main buttons, and shimmers.
- **Success/Correctness**: Emerald Green (`#70E000` / `#38B000`) for correct answers, high scores, and success feedback.
- **Warning/Error**: Crimson Red (`#FF4D6D` / `#C9184A`) for wrong answers, budget exhaustion, or server errors.
- **Glassmorphism**: 0.05 opacity white highlights, card borders with `Border.all(color: Colors.white10)`, and `BackdropFilter` where appropriate.

### Typography
- We use Google Fonts **Outfit** for headings/dashboard stats and **Inter** for descriptions/question text to establish a highly professional, modern presentation.
- Monospace font is reserved for the simulated 58mm thermal receipt preview.

---

## 2. Architecture & Navigation

The layout follows a responsive dashboard grid:
- **Desktop/Tablet**: A sleek side navigation rail with access to all sections, keeping tabs on state and current user info.
- **Mobile**: Dynamic bottom navigation.

### Screen Map
1. **Auth Entrance**: Toggleable register/login cards with text inputs and a premium gradient-styled card frame.
2. **Dashboard Workspace**:
   - **Ingestion Panel**: Drag-and-drop or select screenshots/text transcript input. Select category and syllabus day. Displays nice shimmery spinners during API calls and renders extracted concept blocks in cards.
   - **Study Center**: Spaced repetition questioning card. User inputs text (speech-to-text emulation or direct keyboard input). Submits and gets LLM comparison score card.
   - **Thermal Printer**: Request numerical question generation. Renders a simulated receipt mockup representing paper size (32-character monospace column) with copy-to-clipboard functionality.
   - **Token Tracker & Budgets**: Displays current cost limits, active costs, and interactive line-charts of daily API usage.

---

## 3. Mock Capabilities

To allow complete offline developer evaluation:
- The app implements a `useMockApi` toggle in settings.
- If true, requests are simulated locally with delay to showcase correct screen states, shimmers, and interactive workflows.
- Contains realistic mock responses:
  - Ingestion returns mock concept extraction & questions.
  - Spaced-repetition serves mock questions, processes answers, and adjusts wrong-answer queue.
  - Generates realistic printer layouts and usage logs.