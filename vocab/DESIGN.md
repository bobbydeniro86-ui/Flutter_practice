# Design Specification (UI & Visual System)

This document establishes the comprehensive visual design language for the project. It defines philosophy, color palette, typography, spatial rhythm, motion principles, and component patterns. This specification intentionally avoids product features or workflows, focusing exclusively on visual design, interaction feel, and consistently-applied UI rules.

---

## Design Philosophy

Our design ethos prioritizes clarity, calm, and consistency over decoration or novelty.

### Minimal Surface Area
Reveal only essential information at any given moment. Hide complexity behind deliberate interactions. No cruft, no chrome for chrome's sake. Every visible element should serve a purpose; if it doesn't, remove it.

### Calm Visuals
Interfaces should be quiet, not demanding. Avoid flicker, avoid jitter, avoid unnecessary motion. No loading spinners that flash for a split second. No abrupt layout shifts. No bright colors screaming for attention. The design recedes, letting content take focus.

### Predictable Interactions
One gesture or control = one outcome, always. No mode-dependent behaviors where the same tap does different things. No hidden gestures users must discover by accident. Predictability builds trust and reduces cognitive load.

### Robust Simplicity
Choose straightforward layouts and fewer states over clever tricks. Prefer proven patterns over novel inventions. Simple architectures are easier to reason about, easier to maintain, and less prone to edge-case bugs.

### Consistency
One spacing scale. One type ramp. Unified border weights and radii. Uniform colors. No scattershot design where every screen invents its own rules. Consistency creates a sense of cohesion and polish.

---

## Theme

We employ a dark-first palette optimized for comfortable reading in low-light environments and sustained use.

### Color Palette

| Token | Hex | Usage |
|-------|-----|-------|
| Background | `#000000` | Screen backgrounds; pure black for OLED efficiency and maximum contrast. |
| Card | `#0C0C0C` | Elevated surfaces (modals, cards); subtle lift above background without harsh edges. |
| Card Outline | `#1C1C1C` | Borders, dividers, separators; whisper-thin visual boundaries. |
| Primary Text | `#FFFFFF` | Body text, titles, labels; high contrast for readability. |
| Secondary Text | `#8C8C8C` | Placeholders, hints, muted labels; recedes but remains legible. |
| Dim Red | `#6B3333` | Inline validation errors, subtle alerts; conveys issue without shouting. |
| Destructive Red | Defined in style system | Destructive actions (delete, reset); clear danger signaling. |

### Color Application Principles
- Use `Primary Text` for all actionable labels and content.
- Use `Secondary Text` for non-critical information (e.g., placeholders, empty states).
- Reserve `Dim Red` for inline validation feedback; never for primary actions.
- Destructive actions always use the `Destructive Red` tone; never use it elsewhere to avoid desensitization.
- Avoid introducing new colors; the palette is intentionally constrained to maintain visual discipline.

---

## Typography

### Typeface
Platform default (San Francisco on iOS/macOS, Roboto on Android) via Cupertino widgets. We favor **light (300)** and **regular (400)** weights to maintain a calm, unassuming tone. Avoid bold except for rare emphasis.

### Type Scale

| Token | Size (px) | Weight | Line Height | Usage |
|-------|-----------|--------|-------------|-------|
| Primary Content | 18 | 300 | 1.1 | Main focal content (e.g., center-stage text). |
| Title | 15 | 300 | default | Modal titles, section headers. |
| Body | 14 | 300 | default | General body text, descriptions. |
| Action | 13 | 300 | default | Action labels, button text, controls. |
| Error | 12 | 300 | default | Inline error messages. |

### Typography Guidelines
- **Primary Content**: Used sparingly for the single most important element on screen. Tight line-height (1.1) for density and focus.
- **Titles**: Short, single-line labels. Truncate with ellipsis if necessary.
- **Body & Actions**: Most UI text falls here. Keep line lengths reasonable (<600px effective width).
- **Error Text**: Small but legible; always paired with a visual indicator (e.g., red border).

### Letter Spacing
- Primary content: `0.4` for slight openness.
- All others: default (0).

---

## Iconography

### Source
Cupertino icon set (SF Symbols). Monochrome white (`#FFFFFF`) in dark UI.

### Icon Sizing

| Context | Size (px) |
|---------|-----------|
| Navigation / Action Icons | 18 |
| Checkmarks | 14 |
| Decorative / Empty State | 40 |

### Icon Usage
- Icons should reinforce labels, not replace them (except universally understood symbols like close, menu).
- Never color icons differently from their surrounding text without strong rationale.
- Maintain consistent stroke weight across all icons in a single view.

---

## Spacing Scale

We use a **base-4 scale** for all spacing to maintain mathematical harmony.

| Token | Value (px) | Usage |
|-------|------------|-------|
| xs | 4 | Tight gaps between related rows, chip spacing. |
| s | 6 | Title vertical padding, minimal breathing room. |
| m | 8 | Standard divider gaps, between title and divider, divider and content. |
| l | 10 | Generous row padding (vertical), comfortable touch targets. |
| xl | 12 | Major section gaps, outer modal padding (vertical). |

### Spacing Principles
- **Vertical rhythm**: Stack elements using the scale; avoid arbitrary values like 7 or 11.
- **Horizontal padding**: Typically 14–16 for modals/cards; consistent left/right symmetry.
- **Touch targets**: Minimum 44px effective height (achieved via padding + content).

---

## Layout

### Screen Structure
- **Background**: Pure black (`#000000`).
- **Cards/Modals**: Float on background using `Card` color; no drop shadows (shadows feel heavy in dark UI).
- **Navigation Bars**: Use `Background` color with a 0.5px bottom border in `Card Outline` for subtle separation.

### Optical Centering
Content should feel centered, not mathematically centered. Account for navigation bar weight by applying small negative Y-translate (≈ −20px) to primary content. This compensates for the optical heaviness at the top of the screen.

### Safe Areas
Always respect safe areas (notches, system bars). Wrap primary content in `SafeArea` to avoid clipping.

---

## Modals (Unified Structure)

Modals are the primary mechanism for focused, temporary interactions. We enforce a strict, unified structure across all modals to eliminate visual inconsistency.

### Modal Anatomy

```
┌─────────────────────────────────────┐  ← CupertinoPopupSurface (system)
│ Container (Card #0C0C0C)            │
│   Padding: 16 (L/R), 14 (T), 12 (B)│
│                                     │
│   ┌─ Title ─────────────────┐      │
│   │ V-Padding: 6            │      │  ← Title (centered, 15px, w300)
│   └─────────────────────────┘      │
│   ↕ 8px                             │  ← Title → Divider gap
│   ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━  │  ← Divider (1px, Card Outline)
│   ↕ 8px                             │  ← Divider → Content gap
│                                     │
│   [ Content Rows / Inputs ]        │  ← Content area
│   ↕ 4px (between action rows)      │
│                                     │
└─────────────────────────────────────┘
```

### Modal Specifications

| Property | Value | Rationale |
|----------|-------|-----------|
| Container Padding | `16, 14, 16, 12` | Standard across all modals; 16 horizontal for readability, 14/12 vertical for compact feel. |
| Title V-Padding | `6` | Minimal but sufficient breathing room. |
| Title → Divider Gap | `8` | Consistent rhythm; not too tight, not too loose. |
| Divider | `1px, Card Outline` | Whisper-thin; divides without dominating. |
| Divider → Content Gap | `8` | Matches title gap for symmetry. |
| Between Action Rows | `4` | Compact but clearly separated. |
| Width (Short Modals) | `270px` | Balanced ratio to height; avoids "wide and short" look. |
| Width (Input Modals) | `320px` | Comfortable typing width; prevents cramped input fields. |

### Keyboard Handling
When the keyboard appears, animate **outer padding** (not inner content) using `AnimatedPadding`:
- Duration: `220ms`
- Curve: `easeOut`
- Padding: `viewInsets.bottom + 12`

This prevents the modal container from resizing (which causes jarring height jumps) while smoothly lifting the modal above the keyboard.

### Modal Width Decision Tree
- **Short content** (1–4 simple rows): 270px
- **Input-heavy** (text fields, multiline): 320px
- **Never exceed** 320px to maintain thumb-reachability on mobile.

---

## Controls & Interactive Rows

### Action Rows
Single-line, tappable rows for primary actions.

- **Padding**: `14 (H), 10 (V)` → effective height ≈ 44px (comfortable tap target).
- **Text**: 13px, w300, Primary Text color for enabled actions; Secondary Text for cancel/dismiss actions.
- **Alignment**: Centered text.
- **Touch Feedback**: Use `GestureDetector` to avoid default button blink effects; provide subtle opacity shift if needed.

### Checkbox Rows (Binary Settings)
For toggles like "Revision mode" or "Sort alphabetically."

- **Structure**: Centered row, text-first, then checkbox.
- **Gap**: 10px between text and checkbox.
- **Checkbox**: 19×19 box, 0.8px border (Primary Text), 2px radius.
- **Checkmark**: 14px Cupertino checkmark icon inside when active.
- **Padding**: `14 (H), 10 (V)`.

### Filter Chips
Lightweight, non-blinking toggles.

- **Avoid**: `CupertinoButton` (causes double-press animation).
- **Use**: `GestureDetector` with explicit tap handling.
- **Visual Feedback**: Optional subtle border color shift or opacity change on active state.

### Filter Chip States (Comprehensive Specification)

Filter chips are lightweight, text-only toggles used for filtering content. They avoid the visual weight of buttons or segmented controls, creating a calm, understated selection mechanism.

---

#### Visual Structure

```
┌─────────────────────────────────────────────┐
│ [All (42)]  [Viewed (15)]  [Unviewed (27)] │  ← Row layout
│     ↕6px       ←12px→                       │  ← Spacing
└─────────────────────────────────────────────┘
```

**Composition:**
- Pure text element; no container, background, or border.
- Format: `Label (count)` with space before opening parenthesis.
- Count always shown, even if zero.

---

#### Typography

| Property | Value | Rationale |
|----------|-------|-----------|
| Font Size | 13px | Action-level text; readable but not dominant. |
| Weight | 300 (light) | Consistent with app-wide typography; avoids visual heaviness. |
| Line Height | default | Natural baseline alignment across chips. |
| Letter Spacing | 0 (default) | No adjustment needed at this size. |
| Color (Active) | Primary Text (#FFFFFF) | Full contrast; clearly indicates selection. |
| Color (Inactive) | Secondary Text (#8C8C8C) | Receded but legible; available but not selected. |

**Text Rendering:**
- No text decoration (underline, strikethrough).
- No text shadow or glow effects.
- Use platform default font (San Francisco / Roboto).

---

#### Layout & Spacing

**Horizontal Layout:**
- Chips arranged in a `Row` with `MainAxisAlignment.start`.
- Horizontal gap between chips: **12px** (via `SizedBox(width: 12)`).
- No left/right padding on individual chips (text only, no box).

**Vertical Spacing:**
- Vertical padding: **6px** (top/bottom via `Padding` widget).
- Total effective height: ≈ 25px (6 + 13 + 6).
- Baseline-aligned with surrounding content for visual rhythm.

**Touch Target:**
- Implicit touch area defined by `GestureDetector` wrapping text.
- Effective width: text width + natural overflow (≈ 8–10px beyond text bounds).
- Effective height: ≈ 25px (sufficient for comfortable tap).
- No minimum enforced width; scales naturally with label + count.

---

#### States & Color Behavior

| State | Primary Text | Secondary Text | Interaction Feedback |
|-------|--------------|----------------|----------------------|
| **Active (Selected)** | #FFFFFF | — | None; static color. |
| **Inactive (Unselected)** | — | #8C8C8C | None; static color. |
| **Pressed** | (same as state) | (same as state) | Optional: 80% opacity for 100ms. |
| **Disabled** | N/A | N/A | Chips are always interactive. |

**State Transitions:**
- Instant color change on tap; no fade animation.
- Count updates immediately when data changes (no stale count).
- Active state persists until explicitly changed by user tap.

---

#### Borders & Backgrounds

**Critical Rule: No Visual Container**
- **No background fill**: Chips are transparent; rely entirely on text color for state.
- **No border**: No stroke, no outline, no bounding box in any state.
- **No shadow**: No drop shadow or elevation.
- **No radius**: N/A (no container to round).

**Why No Container?**
- Reduces visual clutter; text-only design feels lighter and cleaner.
- Avoids button-like appearance; chips are ambient, not primary actions.
- Color shift alone is sufficient for state communication.

---

#### Interaction Model

**Primary Interaction (Tap):**
- **Action**: Toggle filter state (active ↔ inactive).
- **Implementation**: Wrap chip in `GestureDetector` with `onTap` callback.
- **Feedback**: Instant color change; optional subtle opacity shift during press (80% for 100ms).
- **Result**: Re-filter content list immediately; count updates reflect filtered state.

**Secondary Interaction (Long-Press):**
- **When**: Optional; context-dependent (e.g., "Reset Viewed" action on Viewed filter).
- **Action**: Show modal with secondary action (e.g., confirmation dialog).
- **Implementation**: Add `onLongPress` to `GestureDetector` where applicable.
- **Feedback**: Trigger modal after 500ms hold (platform default).

**Multi-Touch:**
- Chips do not support multi-select gestures (e.g., shift-tap).
- Only one chip active at a time (mutually exclusive selection).

---

#### Count Display Rules

**Format:**
```
Label (count)
     ↑      ↑
   space   no space inside parens
```

**Examples:**
- `All (42)` ← Standard
- `Viewed (0)` ← Show zero explicitly
- `Unviewed (127)` ← Handles large counts

**Count Updates:**
- Real-time: count changes immediately when underlying data changes.
- No animation on count change; instant text replacement.
- Count color always matches chip state (Primary or Secondary Text).

**Edge Cases:**
- **Negative counts**: Never shown; guard with `max(0, count)`.
- **Very large counts**: No truncation; allow natural width expansion (e.g., `All (9999)`).
- **Loading state**: Show last known count; do not show placeholder like `...` or `-`.

---

#### Accessibility & Usability

**Contrast:**
- Active chip: 21:1 contrast ratio (Primary Text on Background).
- Inactive chip: 6:1 contrast ratio (Secondary Text on Background).
- Both exceed WCAG AA standards for normal text.

**Touch Target Size:**
- Effective height: ≈ 25px (below iOS HIG 44px minimum).
- Justification: Chips are secondary controls in a dense UI; padding context provides additional hit area.
- Horizontal touch area: text width + 8–10px natural overflow.

**Screen Reader Support:**
- Label reads as: "Label, count items, [selected/unselected], button".
- Example: "All, 42 items, selected, button".
- Implement via semantic labels in Flutter (`Semantics` widget).

**Keyboard Navigation:**
- Not applicable; touch-first interface.
- If keyboard support added later: tab between chips, space/enter to toggle.

---

#### Implementation Guidelines

**Structure (Flutter/Cupertino example):**
```dart
GestureDetector(
  onTap: () { /* toggle state */ },
  onLongPress: () { /* optional secondary action */ }, // if applicable
  child: Padding(
    padding: EdgeInsets.symmetric(vertical: 6),
    child: Text(
      '$label ($count)',
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w300,
        color: isSelected ? primaryText : secondaryText,
      ),
    ),
  ),
)
```

**Layout (Horizontal arrangement):**
```dart
Row(
  children: [
    _buildChip('All', allCount, isAllSelected),
    SizedBox(width: 12),
    _buildChip('Viewed', viewedCount, isViewedSelected),
    SizedBox(width: 12),
    _buildChip('Unviewed', unviewedCount, isUnviewedSelected),
  ],
)
```

**State Management:**
- Single source of truth for active filter (e.g., `FilterState` enum).
- Tap handler updates state, triggers re-render with new `isSelected` values.
- Avoid double-press animations from `CupertinoButton`; use `GestureDetector` for full control.

---

#### Design Rationale

**Why Text-Only?**
- Reduces visual weight; keeps focus on filterable content, not the filter UI itself.
- Faster to scan; no need to parse button shapes or borders.

**Why No Animation?**
- Instant feedback feels snappier; animations can feel sluggish for rapid toggling.
- Consistency with app-wide minimal-motion philosophy.

**Why 12px Horizontal Gap?**
- From spacing scale (xl tier); visually separates chips without excessive space.
- Comfortable thumb travel between chips on mobile.

**Why 6px Vertical Padding?**
- From spacing scale (s tier); minimal but prevents chips from feeling cramped.
- Aligns with other compact UI elements (e.g., small action rows).

**Why Allow Long-Press?**
- Provides power-user shortcut for related actions without cluttering UI with extra buttons.
- Optional; only add where secondary action is contextually relevant.

---

#### Do / Don't

**Do:**
- Always show count, even if zero.
- Keep labels short (1–2 words max).
- Maintain consistent gap (12px) between all chips.
- Use Primary/Secondary Text colors exclusively for state.
- Test tap targets on smallest supported device.

**Don't:**
- Add background fills or borders; chips are text-only.
- Animate color transitions; instant change only.
- Truncate counts; allow natural width expansion.
- Use chips for primary actions; they're for filtering/toggling only.
- Introduce multi-select gestures; keep interaction model simple.

---

#### Variations & Extensions

**Alternative Layouts:**
- If horizontal space is constrained, stack chips vertically with 8px gap.
- Maintain all other properties (typography, color, padding).

**Alternative Counts:**
- Percentage format acceptable if contextually clearer (e.g., `Viewed (35%)`).
- Always prefer absolute counts for transparency.

**Additional States:**
- If "All" is not a real filter but a reset action, consider styling it differently (e.g., always Primary Text).
- Document any deviations clearly to avoid inconsistency.

---

## Navigation Bars

### Structure
- **Background**: `Background` color.
- **Bottom Border**: 0.5px, `Card Outline` (subtle separation from content).
- **Leading**: Back button + title (left-aligned).
- **Trailing**: Action icons (right-aligned).

### Icon Placement
- **Size**: 18px.
- **Top Inset**: ≈2px (optical vertical centering).
- **Horizontal Nudge**: Small X-translate (+6px) acceptable for optical balance against system insets.

### Alignment Principles
- Keep content aligned cleanly; avoid transforms except for subtle optical adjustments.
- Use `leadingWidth` if necessary to prevent leading content from clipping trailing icons.

---

## Motion & Animation

### Philosophy
Motion should be purposeful, not decorative. Every animation must serve a function: provide feedback, guide attention, or smooth a transition.

### Timing

| Type | Duration | Curve | Usage |
|------|----------|-------|-------|
| Page Transition | 50–150ms | Linear or ease | Snappy screen changes; fade-based. |
| Keyboard Shift | 220ms | easeOut | Modal lifts above keyboard; smooth, natural. |
| Hover/Press Feedback | 100ms | easeInOut | Subtle state changes. |

### Animation Principles
- **No spinners** that flash briefly; show nothing instead.
- **No layout thrashing**; pre-calculate sizes or animate outer containers.
- **No large translations**; prefer small, meaningful movements.

---

## Density & Proportions

### Modal Aspect Ratios
- **Short modals**: Width ≈ height × 1.2–1.5 (avoid letterbox look).
- **Input modals**: Prioritize width for comfortable typing.

### Inter-Element Spacing
- **Title/Divider**: 8px (top and bottom).
- **Action Rows**: 4px between rows; 0px if visually grouped differently (e.g., settings rows).
- **Content Blocks**: 10–12px for major sections.

---

## Accessibility & Usability

### Contrast
- All text meets WCAG AA contrast ratios on dark background.
- Primary Text on Background: 21:1 (excellent).
- Secondary Text on Background: 6:1 (good).

### Touch Targets
- Minimum 44px effective height (iOS HIG standard).
- Achieved via padding + content; never rely on small hit areas.

### Visual Hierarchy
- Size, weight, and color create hierarchy.
- Never rely on color alone; combine with size/position cues.

### Separators
- Use subtle `Card Outline` dividers; never heavy lines that dominate.

---

## Design Decisions & Rationale

### Why Dark-First?
- OLED efficiency (pure black = pixel off).
- Reduced eye strain in low-light.
- Modern, focused aesthetic.

### Why No Shadows?
- Shadows feel heavy and dated in flat, dark UI.
- Subtle color shifts (`Card` vs `Background`) provide sufficient elevation.

### Why Tight Line Heights?
- Increases information density without sacrificing readability.
- Creates focused, compact UI that respects screen real estate.

### Why 270px for Short Modals?
- Prevents "wide and stubby" modal appearance.
- Feels balanced and intentional, not stretched.

### Why Animate Outer Padding (Not Content)?
- Prevents jarring height changes that break visual continuity.
- Smooth, natural lift that feels like the modal is "floating" up.

### Why 4px Between Action Rows?
- Compact but clearly separated.
- Avoids visual clutter of larger gaps while maintaining clarity.

---

## Do / Don't

### Do
- Use the spacing scale religiously (4, 6, 8, 10, 12).
- Maintain symmetry in padding (L/R should match unless optically justified).
- Keep action labels short and clear.
- Test on smallest supported screen size.
- Respect safe areas.

### Don't
- Introduce arbitrary spacing values (e.g., 7, 11, 15).
- Mix border radii within a single surface.
- Allow modals to resize height when keyboard appears; animate padding instead.
- Use color as the sole differentiator; combine with text/icons.
- Add animations without clear purpose.

---

## Implementation Notes

These rules are UI-only and framework-agnostic (though examples use Flutter/Cupertino). Apply them universally across screens, modals, and components. When deviating from these rules:
1. Document the rationale.
2. Ensure the deviation is intentional, not accidental.
3. Minimize exceptions to preserve consistency.

This spec is a living document. Update it as design evolves, but resist change for change's sake. Consistency over novelty.
