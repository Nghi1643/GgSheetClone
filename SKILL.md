---
name: design-system-googlesheet
description: Creates implementation-ready design-system guidance with tokens, component behavior, and accessibility standards. Use when creating or updating UI rules, component specifications, or design-system documentation.
---

<!-- TYPEUI_SH_MANAGED_START -->

# googlesheet

## Mission
Deliver implementation-ready design-system guidance for googlesheet that can be applied consistently across e-commerce storefront interfaces.

## Brand
- Product/brand: googlesheet
- URL: https://docs.google.com/spreadsheets/d/1dW_xW-o78T3HKfHMi-eIiMa75qGgMVAbBtJUvZsNrl4/edit?hl=vi&gid=0#gid=0
- Audience: online shoppers and consumers
- Product surface: e-commerce storefront

## Style Foundations
- Visual style: structured, accessible, implementation-first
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
concise, confident, implementation-focused

## Rules: Do
- Use semantic tokens, not raw hex values in component guidance.
- Every component must define required states: default, hover, focus-visible, active, disabled, loading, error.
- Responsive behavior and edge-case handling should be specified for every component family.
- Accessibility acceptance criteria must be testable in implementation.

## Rules: Don't
- Do not allow low-contrast text or hidden focus indicators.
- Do not introduce one-off spacing or typography exceptions.
- Do not use ambiguous labels or non-descriptive actions.

## Guideline Authoring Workflow
1. Restate design intent in one sentence.
2. Define foundations and tokens.
3. Define component anatomy, variants, and interactions.
4. Add accessibility acceptance criteria.
5. Add anti-patterns and migration notes.
6. End with QA checklist.

## Required Output Structure
- Context and goals
- Design tokens and foundations
- Component-level rules (anatomy, variants, states, responsive behavior)
- Accessibility requirements and testable acceptance criteria
- Content and tone standards with examples
- Anti-patterns and prohibited implementations
- QA checklist

## Component Rule Expectations
- Include keyboard, pointer, and touch behavior.
- Include spacing and typography token requirements.
- Include long-content, overflow, and empty-state handling.

## Quality Gates
- Every non-negotiable rule must use "must".
- Every recommendation should use "should".
- Every accessibility rule must be testable in implementation.
- Prefer system consistency over local visual exceptions.

<!-- TYPEUI_SH_MANAGED_END -->
