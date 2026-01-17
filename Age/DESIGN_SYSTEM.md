# Design System & Style Guide

## Design Philosophy
**Minimalist Dark Theme** — Clean, uncluttered interface with light typography on pure black backgrounds. Every element serves a purpose; no decorative flourishes. Consistency over variety. Subtle over loud.

**Core Principles:**
- **Minimalism**: Remove unnecessary text, borders, and decorations
- **Consistency**: Same patterns everywhere (never mix dialog styles)
- **Restraint**: Light font weights, subtle colors, gentle spacing
- **Clarity**: White text for primary content, gray for secondary
- **Polish**: Custom-styled modals instead of default system dialogs

---

## Color Palette

```dart
class AppColors {
  static const Color background = Color(0xFF000000);      // Pure black
  static const Color card = Color(0xFF0C0C0C);            // Very dark gray
  static const Color cardOutline = Color(0xFF1C1C1C);     // Dark gray borders
  static const Color primaryText = Color(0xFFFFFFFF);     // White
  static const Color secondaryText = Color(0xFF8C8C8C);   // Medium gray
  static const Color mint = Color(0xFF5AD0A0);            // Accent color
  static const Color red = Color(0xFFE17878);             // Destructive actions
  static const Color dimRed = Color(0xFF6B3333);          // Error borders
}
```

---

## Typography Philosophy

**Light & Readable** — Almost everything uses font weight 300 (light). This creates an elegant, understated feel. Only titles/headings use 400 (normal), never bold.

### Type Scale

| Element | Size | Weight | Color | Use Case |
|---------|------|--------|-------|----------|
| **App base** | 15px | 300 | Primary | Default app text |
| **Modal titles** | 15px | 300 | Primary | Popup headers |
| **Navigation titles** | 15px | 400 | Primary | Top bar titles (only 400 used) |
| **Body text** | 14px | 300 | Primary | Content, messages |
| **Secondary text** | 14px | 300 | Secondary | Descriptions, placeholders |
| **Action buttons** | 13px | 300 | Dynamic | Modal action rows |
| **Small labels** | 12px | 300 | Secondary | Timestamps, captions |

### Letter Spacing
- Base text: `0.15`
- Tight spacing for data: `0.2`
- Wide spacing for numbers: `1.4` (with tabular figures)

### Line Height
- Body text: `1.3` (tight, clean paragraphs)
- Default: `1.0` (single line elements)

### Typography Examples
```dart
// Primary content
TextStyle(fontSize: 14, fontWeight: FontWeight.w300, color: AppColors.primaryText)

// Secondary/muted content
TextStyle(fontSize: 14, fontWeight: FontWeight.w300, color: AppColors.secondaryText)

// Titles (only place to use 400)
TextStyle(fontSize: 15, fontWeight: FontWeight.w400, color: AppColors.primaryText)

// Action buttons
TextStyle(fontSize: 13, fontWeight: FontWeight.w300, color: AppColors.primaryText)

// Small labels
TextStyle(fontSize: 12, fontWeight: FontWeight.w300, color: AppColors.secondaryText)
```

---

## Button & Action Philosophy

**Subtle & Text-Based** — No heavy button backgrounds or borders. Actions are text labels with proper spacing and colors to indicate hierarchy.

### Button Sizes & Touch Targets
- **Action rows**: 10px vertical padding, 14px horizontal
- **Icon buttons**: 4px padding, 18-20px icon size
- **Touch target**: Minimum 44x44 points (iOS standard)

### Button Styling Approach
- **Primary actions**: White text, no background
- **Secondary actions**: Gray text, no background  
- **Destructive actions**: Red text, no background
- **Spacing between**: 4px vertical gap

**No heavy styling:** Avoid thick borders, gradients, shadows on buttons. Let color and typography create hierarchy.

---

## Modal & Dialog Philosophy

**Custom Always** — Never use default `CupertinoAlertDialog` or material dialogs. Always build custom popups with `CupertinoPopupSurface` for complete control and consistency.

### Modal Structure Philosophy
1. **Title says it all** — No extra descriptive text below title
2. **Clean separation** — Single pixel divider lines
3. **Actions as rows** — Tappable full-width rows, not side-by-side buttons
4. **Cancel at top** — Less destructive actions first, destructive last

### Modal Sizes
- **Standard width**: 320px max
- **With large inputs**: 340px max
- **Padding**: 16px horizontal, 14px top, 12px bottom
- **Never full screen** unless it's a page (editor, etc.)

---

## Component Patterns

### 1. Modal Popup (Standard Pattern)

**Structure:**
- Dark card container (`AppColors.card`)
- Centered with max width constraint (320px)
- Uses `CupertinoPopupSurface` instead of `CupertinoAlertDialog`
- Title → Divider → Actions (no description text between)

**Code Template:**
```dart
showCupertinoModalPopup<void>(
  context: context,
  builder: (BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 320),
      child: CupertinoPopupSurface(
        isSurfacePainted: true,
        child: Container(
          color: AppColors.card,
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              // Title
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text(
                  'Title',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.primaryText,
                    fontSize: 15,
                    fontWeight: FontWeight.w300,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Container(height: 1, color: AppColors.cardOutline),
              const SizedBox(height: 8),
              
              // Actions using _ActionRow
              _ActionRow(
                label: 'Action',
                color: AppColors.primaryText,
                onTap: () => Navigator.of(context).pop(),
              ),
              const SizedBox(height: 4),
              _ActionRow(
                label: 'Cancel',
                color: AppColors.secondaryText,
                onTap: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    ),
  ),
);
```

### 2. Action Row Component

**Purpose:** Clickable row for modal actions, consistent padding and styling.

**Code:**
```dart
class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.label,
    required this.color,
    required this.onTap,
  });

  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Align(
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 13,
              fontWeight: FontWeight.w300,
            ),
          ),
        ),
      ),
    );
  }
}
```

**Usage Guidelines:**
- Primary actions: `AppColors.primaryText`
- Cancel/secondary: `AppColors.secondaryText`
- Destructive actions: `AppColors.red`
- Spacing between rows: `SizedBox(height: 4)`

### 3. Confirmation Modal (No Description Text)

**Pattern:** Title → Divider → Actions only (no descriptive text)

```dart
showCupertinoModalPopup<bool>(
  context: context,
  builder: (BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 320),
      child: CupertinoPopupSurface(
        isSurfacePainted: true,
        child: Container(
          color: AppColors.card,
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Align(
                  alignment: Alignment.center,
                  child: Text(
                    'Delete Event',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.primaryText,
                      fontSize: 15,
                      fontWeight: FontWeight.w300,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Container(height: 1, color: AppColors.cardOutline),
              const SizedBox(height: 8),
              _ActionRow(
                label: 'Cancel',
                color: AppColors.secondaryText,
                onTap: () => Navigator.of(context).pop(false),
              ),
              const SizedBox(height: 4),
              _ActionRow(
                label: 'Delete',
                color: AppColors.red,
                onTap: () => Navigator.of(context).pop(true),
              ),
            ],
          ),
        ),
      ),
    ),
  ),
);
```

### 4. Message Modal (Info Display)

**Pattern:** Message text → Divider → OK action

```dart
Future<void> _showMessage(String text) {
  return showCupertinoModalPopup<void>(
    context: context,
    builder: (BuildContext context) => Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 320),
        child: CupertinoPopupSurface(
          isSurfacePainted: true,
          child: Container(
            color: AppColors.card,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Text(
                    text,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.primaryText,
                      fontSize: 14,
                      fontWeight: FontWeight.w300,
                      height: 1.3,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Container(height: 1, color: AppColors.cardOutline),
                const SizedBox(height: 8),
                _ActionRow(
                  label: 'OK',
                  color: AppColors.primaryText,
                  onTap: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
```

### 5. Input Modal (With Text Field)

**Pattern:** Title → Divider → TextField → Divider → Actions

```dart
final TextEditingController controller = TextEditingController();

final String? result = await showCupertinoModalPopup<String>(
  context: context,
  builder: (BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 340),
      child: CupertinoPopupSurface(
        isSurfacePainted: true,
        child: Container(
          color: AppColors.card,
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Align(
                  alignment: Alignment.center,
                  child: Text(
                    'Title',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.primaryText,
                      fontSize: 15,
                      fontWeight: FontWeight.w300,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Container(height: 1, color: AppColors.cardOutline),
              const SizedBox(height: 10),
              CupertinoTextField(
                controller: controller,
                placeholder: 'Placeholder text',
                maxLines: 8,
                minLines: 4,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                style: const TextStyle(
                  color: AppColors.primaryText,
                  fontSize: 14,
                  fontWeight: FontWeight.w300,
                ),
                placeholderStyle: const TextStyle(
                  color: AppColors.secondaryText,
                  fontSize: 14,
                  fontWeight: FontWeight.w300,
                ),
                cursorColor: AppColors.primaryText,
                decoration: BoxDecoration(
                  color: CupertinoColors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.cardOutline),
                ),
              ),
              const SizedBox(height: 10),
              Container(height: 1, color: AppColors.cardOutline),
              const SizedBox(height: 8),
              _ActionRow(
                label: 'Confirm',
                color: AppColors.primaryText,
                onTap: () => Navigator.of(context).pop(controller.text.trim()),
              ),
              const SizedBox(height: 4),
              _ActionRow(
                label: 'Cancel',
                color: AppColors.secondaryText,
                onTap: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),Philosophy

**8px Grid System** — Major elements use 8px increments (8, 16, 24). Minor spacing uses 4px increments (4, 6, 10, 12). Creates visual rhythm and consistency.

### Spacing Scale

| Size | Use Case |
|------|----------|
| **4px** | Between action rows |
| **6px** | Text padding (vertical) |
| **8px** | Standard gap (title→divider, divider→content) |
| **10px** | Around text fields |
| **12px** | Modal bottom padding, horizontal text field padding |
| **14px** | Modal top padding, action row horizontal padding |
| **16px** | Modal horizontal padding, section breaks |
| **20px** | Card content padding (horizontal) |

### Modal Spacing Pattern
```
ConVisual Elements

### Borders & Dividers
**Subtle separation** — Use 1px lines in dark gray (`cardOutline`) to separate sections. Never thick borders.

```dart
// Divider line
Container(height: 1, color: AppColors.cardOutline)

// Text field border
Border.all(color: AppColors.cardOutline)

// Error state border
Border.all(color: AppColors.dimRed)
```

### Corners & Roundness
- **Text fields**: `10px` border radius
- **Cards/containers**: `8px` border radius (if needed)
- **Modals**: Handled by `CupertinoPopupSurface` (system default)

### Shadows
**Minimal to none** — Only on dragged items for depth perception. No drop shadows on static elements.

### Opacity
- **Disabled states**: No opacity reduction (use gray color instead)
- **Dragging**: `0.3` opacity for original while dragging
- **Generally avoid**: Use color changes over transparency*Card content**: `10px vertical × 20px horizontal`
- **Icon buttons**: `4px all around
    fontSize: 14,
    fontWeight: FontWeight.w300,
  ),
  placeholderStyle: const TextStyle(
    color: AppColors.secondaryText,
    fontSize: 14,
    fontWeight: FontWeight.w300,
  ),
  cursorColor: AppColors.primaryText,
  decoration: BoxDecoration(
    color: CupertinoColors.transparent,
    borderRadius: BorderRadius.circular(10),
    border: Border.all(
      color: _hasError ? AppColors.dimRed : AppColors.cardOutline,
    ),
  ),
)
```

---

## Spacing System

### Modal Padding
- Container: `EdgeInsets.fromLTRB(16, 14, 16, 12)`
- Title padding: `EdgeInsets.symmetric(vertical: 6)`

### Vertical Spacing
- After title before divider: `SizedBox(height: 8)`
- After divider before content: `SizedBox(height: 8)`
- Between action rows: `SizedBox(height: 4)`
- Around text fields: `SizedBox(height: 10)`

### Horizontal Spacing
- Modal max width: `320px` (standard) or `340px` (with large inputs)
- Action row padding: `EdgeInsets.symmetric(horizontal: 14, vertical: 10)`
- Text field padding: `EdgeInsets.symmetric(horizontal: 12, vertical: 10)`

---

## Layout Patterns

### Divider Lines
```dart
Container(height: 1, color: AppColors.cardOutline)
```

### Centered Content
```dart
Column(
  mainAxisSize: MainAxisSize.min,
  crossAxisAlignment: CrossAxisAlignment.center,
  children: [...]
)
```

---

## Navigation Bar (Event Editor)

```dart
CupInteraction Design

### Feedback & States
- **Tap feedback**: Native iOS haptics, no visual feedback needed (system handles)
- **Loading states**: System `CupertinoActivityIndicator` (white on dark)
- **Error states**: Red text or red border, no icons or symbols
- **Success**: Brief message popup, no celebratory animations

### Disabled States
- **Color approach**: Gray text color instead of opacity
- **Icons**: `AppColors.secondaryText` for disabled
- **Never**: Reduce opacity or add overlays

---

## Design Sensibility

### What We Value
1. **Minimalism** — Remove everything unnecessary; title is often enough
2. **Consistency** — Same pattern everywhere; no variety for variety's sake
3. **Restraint** — Light colors, light weights, gentle spacing
4. **Clarity** — White for important, gray for less important, red for danger
5. **Polish** — Custom components that feel intentional, not default
6. **Elegance** — Beauty through simplicity, not decoration

### What We Avoid
- ❌ Heavy font weights (bold, except 400 for titles)
- ❌ Bright saturated colors (except mint accent)
- ❌ Thick borders or outlines
- ❌ Drop shadows on static elements
- ❌ Gradients or textures
- ❌ Decorative icons or illustrations
- ❌ Verbose text or descriptions
- ❌ Default system dialogs
- ❌ Inconsistent spacing
- ❌ Mixing dialog patterns

### Our Taste
**Understated over loud** — Think Apple's design: confident enough to be subtle. Clean typography, generous whitespace, purposeful hierarchy. Every pixel earns its place.

**Dark over light** — Pure black (#000000), not dark gray. Creates OLED-friendly design and dramatic contrast.

**Custom over default** — Build custom popups to control every detail. Consistency is worth the extra code.

---

## Quick Reference

### Modal Checklist
- ✅ Uses `CupertinoPopupSurface`
- ✅ 320px max width (340px if large input)
- ✅ Title in 15px/300 weight
- ✅ No description text between title and actions
- ✅ 1px dividers
- ✅ Action rows with `_ActionRow` component
- ✅ 4px spacing between actions
- ✅ Proper color coding (white/gray/red)

### Button Checklist
- ✅ Text-only, no background
- ✅ 13px font size
- ✅ 300 weight
- ✅ 10px vertical padding
- ✅ Full-width tappable (for modal actions)
- ✅ Color indicates hierarchy

### Typography Checklist
- ✅ 300 weight for everything except navigation titles
- ✅ 15px base, 14px content, 13px actions, 12px labels
- ✅ White for primary, gray for secondary
- ✅ 0.15 letter spacing (or specific for numbers
        'Save',
        style: TextStyle(
          color: AppColors.primaryText,
          fontSize: 14,
          fontWeight: FontWeight.w300,
        ),
      ),
    ),
  ),
)
```

---

## Theme Configuration

```dart
CupertinoApp(
  title: 'App Name',
  debugShowCheckedModeBanner: false,
  theme: CupertinoThemeData(
    brightness: Brightness.dark,
    primaryColor: AppColors.mint,
    scaffoldBackgroundColor: AppColors.background,
    textTheme: CupertinoTextThemeData(
      textStyle: TextStyle(
        color: AppColors.primaryText,
        fontSize: 15,
        fontWeight: FontWeight.w300,
        letterSpacing: 0.15,
      ),
    ),
  ),
  home: HomePage(),
)
```

---

## Design Principles

1. **Consistency**: All modals use the same popup pattern (never use `CupertinoAlertDialog`)
2. **Minimalism**: No unnecessary text or decorations; titles speak for themselves
3. **Dark Theme**: Pure black background with subtle gray cards
4. **Typography**: Light weight (300) for almost all text; only titles use 400
5. **Spacing**: Consistent 8px rhythm for major elements, 4px for minor
6. **Colors**: White text on dark cards, gray for secondary, red for destructive
7. **Borders**: Subtle outlines (`cardOutline`) separate elements without being loud

---

## Common Patterns Summary

### Modal Types
1. **Action menu**: Title + multiple action rows
2. **Confirmation**: Title + Cancel/Confirm rows (no description)
3. **Message**: Text + OK row
4. **Input**: Title + text field + action rows

### Action Colors
- Primary/confirm: `primaryText` (white)
- Cancel/secondary: `secondaryText` (gray)
- Destructive: `red`

### Never Use
- `CupertinoAlertDialog` (use `CupertinoPopupSurface` instead)
- Default system dialogs
- Heavy font weights (except title at 400)
- Bright or saturated colors (except accent mint)
