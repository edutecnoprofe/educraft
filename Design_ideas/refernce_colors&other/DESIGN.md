```markdown
# Design System Document: The Playful Polymath

## 1. Overview & Creative North Star: "Tactile Joy"
This design system rejects the clinical, rigid structures of traditional educational software. Our Creative North Star is **Tactile Joy**. We treat the digital interface as a physical, modular playground where learning feels like an act of discovery rather than a chore. 

To achieve a "High-End Editorial" feel for children, we move away from flat, "clip-art" aesthetics toward a sophisticated, layered environment. We break the grid with intentional asymmetry—overlapping cards, floating game controls, and oversized typography—to create a sense of wonder and motion. The experience should feel like a premium, interactive pop-up book: clean, expansive, and deeply intentional.

---

## 2. Colors: Vibrancy Through Depth
We avoid the "primary color" trap of typical kids' apps. Instead, we use a curated palette of sophisticated tones that provide energy without overstimulation.

*   **Primary (`#005da4`):** Our "Intellectual Blue." Used for focal points and active learning states.
*   **Secondary (`#00693f`):** Our "Growth Green." Represents progress, completion, and success.
*   **Tertiary (`#725800`):** Our "Discovery Gold." Used for highlights, achievements, and playful accents.

### The "No-Line" Rule
**Explicit Instruction:** Designers are prohibited from using 1px solid borders to section content. Boundaries must be defined solely through background color shifts. A `surface-container-low` card sitting on a `surface` background provides all the definition a child needs to understand a clickable area.

### Surface Hierarchy & Nesting
Treat the UI as stacked sheets of fine, heavy-weight paper. 
*   **Base:** `surface` (`#f5f6ff`)
*   **Sections:** `surface-container-low` (`#edf0ff`)
*   **Interactive Cards:** `surface-container-lowest` (`#ffffff`) for maximum "pop."

### The "Glass & Gradient" Rule
To elevate the app from "standard" to "premium," floating game controls and file upload modals should use **Glassmorphism**. Utilize `surface_container_lowest` with a 70% opacity and a `20px` backdrop-blur. 
**Signature Textures:** Apply a subtle linear gradient from `primary` to `primary-container` on major CTAs to give them a "squishy," pressable feel.

---

## 3. Typography: The Friendly Authority
We use a dual-font system to balance playfulness with high legibility.

*   **Display & Headlines (Plus Jakarta Sans):** A modern sans-serif with a high x-height and friendly apertures. Use `display-lg` (3.5rem) for big "Win" screens and `headline-md` (1.75rem) for lesson titles. The intentional weight of Plus Jakarta Sans provides the "editorial" authority.
*   **Body & Labels (Be Vietnam Pro):** A clean, professional face that ensures students can read long-form content without eye strain. `body-lg` (1rem) is our standard for instructions.

The hierarchy is driven by extreme scale: pair a `display-sm` headline with a `label-md` metadata tag to create a sophisticated, asymmetric layout that feels custom-designed.

---

## 4. Elevation & Depth: Tonal Layering
We do not use structural lines. We use light.

*   **The Layering Principle:** Depth is achieved by "stacking." A `surface-container-highest` navigation bar should feel like it is sitting physically above a `surface-container` content area.
*   **Ambient Shadows:** For floating game controls, use an extra-diffused shadow: `box-shadow: 0 20px 40px rgba(28, 46, 81, 0.06)`. Note the color: we use a tint of `on-surface` (`#1c2e51`) rather than pure black to keep the light feeling natural.
*   **The "Ghost Border" Fallback:** If a border is required for a file-upload drop zone, use `outline-variant` at **20% opacity**. It should feel like a suggestion of a container, not a cage.

---

## 5. Components: Tactile Interactivity

### Buttons (The "Soft-Press" Style)
*   **Primary:** Gradient from `primary` to `primary_container`. `xl` (3rem) rounded corners. White text (`on_primary`).
*   **Secondary:** `surface-container-high` background with `primary` text. No border.
*   **Interactions:** On hover/active, use a slight scale-down (0.98) to mimic a physical button being pressed.

### File Upload (The "Cloud Drop")
*   **Styling:** A large, `lg` (2rem) rounded container using `surface-container-low`. 
*   **The Look:** Use an oversized `primary` icon. Instead of a "Browse" button, use a large `headline-sm` text prompt. Forbid dividers; use `2rem` of vertical padding between the icon and the text.

### Game Controls (The "Floating Console")
*   **Styling:** A `full` rounded (pill-shaped) floating bar.
*   **Visuals:** Use Glassmorphism (70% opacity `surface_container_lowest`) with a heavy backdrop blur.
*   **Layout:** Group actions using generous spacing (`1.5rem`) rather than vertical lines.

### Cards & Lists
*   **Rule:** Forbid divider lines. 
*   **Separation:** Distinguish list items by alternating between `surface-container-lowest` and `surface-container-low`, or simply by using `1rem` of vertical white space.

---

## 6. Do's and Don'ts

### Do:
*   **Do** use asymmetrical margins. If a card is centered, try offsetting the headline to the left to create a "designer" feel.
*   **Do** use the `xl` (3rem) roundedness for large containers to emphasize the "friendly" aesthetic.
*   **Do** prioritize "breathing room." If you think there's enough white space, add 20% more.

### Don't:
*   **Don't** use 100% black text. Always use `on-surface` (`#1c2e51`) for a softer, premium look.
*   **Don't** use sharp corners. The `none` and `sm` roundedness tokens should be avoided except for very small internal UI elements.
*   **Don't** use traditional drop shadows. If it looks like a "Photoshop" shadow, it’s too heavy. Stick to the Ambient Shadow spec.
*   **Don't** cram information. If a screen feels busy, split it into a multi-step "journey." Education is about focus.

---

## 7. Spacing & Rhythm
We follow a strict 8px/4px base, but we apply it with "Editorial Intent." For example, a "Lesson Card" should have `32px` (2rem) of internal padding to feel like a premium object, rather than a cramped data container. Use the `xl` (3rem) corner radius on the top-left and bottom-right corners only on specific hero elements to create a custom, "signature" brand shape.```