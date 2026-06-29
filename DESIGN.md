# googlesheet

## Mission
Create implementation-ready, token-driven UI guidance for googlesheet that is optimized for consistency, accessibility, and fast delivery across e-commerce storefront.

## Brand
- Product/brand: googlesheet
- URL: https://docs.google.com/spreadsheets/d/1dW_xW-o78T3HKfHMi-eIiMa75qGgMVAbBtJUvZsNrl4/edit?hl=vi&gid=0#gid=0
- Audience: online shoppers and consumers
- Product surface: e-commerce storefront

## Style Foundations
- Visual style: structured, tokenized, content-first
- Main font style: `font.family.primary=Google Sans`, `font.family.stack=Google Sans, Roboto, sans-serif`, `font.size.base=13px`, `font.weight.base=500`, `font.lineHeight.base=28px`
- Typography scale: `font.size.xs=13px`, `font.size.sm=13.33px`, `font.size.md=14px`, `font.size.lg=18px`
- Color palette: `color.text.primary=color(srgb 0.121569 0.121569 0.121569 / 0.7)`, `color.text.secondary=#1f1f1f`, `color.text.tertiary=#444746`, `color.text.inverse=#1155cc`, `color.surface.base=#f0f4f9`, `color.border.default=#000000`, `color.surface.raised=#ffffff`, `color.surface.strong=#f8fafd`
- Spacing scale: `space.1=1px`, `space.2=2px`, `space.3=3px`, `space.4=4px`, `space.5=5px`, `space.6=6px`, `space.7=7px`, `space.8=8px`
- Radius/shadow/motion tokens: `radius.xs=1px`, `radius.sm=4px`, `radius.md=33px`, `radius.lg=50px`, `radius.xl=100px` | `motion.duration.instant=300ms`

## Accessibility
- Target: WCAG 2.2 AA
- Keyboard-first interactions required.
- Focus-visible rules required.
- Contrast constraints required.

## Writing Tone
Concise, confident, implementation-focused.

## Rules: Do
- Use semantic tokens, not raw hex values, in component guidance.
- Every component must define states for default, hover, focus-visible, active, disabled, loading, and error.
- Component behavior should specify responsive and edge-case handling.
- Interactive components must document keyboard, pointer, and touch behavior.
- Accessibility acceptance criteria must be testable in implementation.

## Rules: Don't
- Do not allow low-contrast text or hidden focus indicators.
- Do not introduce one-off spacing or typography exceptions.
- Do not use ambiguous labels or non-descriptive actions.
- Do not ship component guidance without explicit state rules.

## Guideline Authoring Workflow
1. Restate design intent in one sentence.
2. Define foundations and semantic tokens.
3. Define component anatomy, variants, interactions, and state behavior.
4. Add accessibility acceptance criteria with pass/fail checks.
5. Add anti-patterns, migration notes, and edge-case handling.
6. End with a QA checklist.

## Required Output Structure
- Context and goals.
- Design tokens and foundations.
- Component-level rules (anatomy, variants, states, responsive behavior).
- Accessibility requirements and testable acceptance criteria.
- Content and tone standards with examples.
- Anti-patterns and prohibited implementations.
- QA checklist.

## Component Rule Expectations
- Include keyboard, pointer, and touch behavior.
- Include spacing and typography token requirements.
- Include long-content, overflow, and empty-state handling.
- Include known page component density: buttons (381), cards (205), inputs (9), links (6), navigation (2), tables (2).


## Quality Gates
- Every non-negotiable rule must use "must".
- Every recommendation should use "should".
- Every accessibility rule must be testable in implementation.
- Teams should prefer system consistency over local visual exceptions.
