# Mental Arithmetic – Focused Trainer

A minimal, robust, and distraction-free mental arithmetic training tool. Two surfaces only:
- Main calculation screen (single centered expression)
- Settings menu (via three-dot icon)

The app is silent: no scores, no streaks, no correctness feedback. Your loop is: see expression → compute mentally → move on.

## Core Features
- Operators: +, −, ×, ÷ (multi-select; if all deselected, auto-enable all)
- Operand digits: 1–4 digit multi-select with adjacency expansion; optional separate A/B ranges
- Modes: Manual (swipe to advance) or Paced (0.75s/1s/1.5s/2s auto-advance)
- Two-finger tap: pauses paced mode silently
- Solution visibility: None or brief fade (≈400ms) of previous expression’s solution
- Division rules enforced: A ≥ B, perfect divisibility, no 0/1 divisor, no A == B, non-trivial quotients
- Trivial suppression: avoids 0/1 involvement and single-digit pairs unless only 1-digit selected; favors carry/borrow; de-amplifies powers/multiples of 10

## Run

```powershell
cd mental_arithmetic
flutter run
```

To run tests:

```powershell
cd mental_arithmetic
flutter test
```

## Design System
Dark-first Cupertino styling, high contrast text, single spacing scale, and short, subtle fades. See lib/design/design.dart.

## Notes
- State is centralized and deterministic (lib/state/app_state.dart)
- Generator is isolated and testable (lib/generator/*)
- UI exposes only essential controls; generator complexity is internal
