# PRD-01: Practice Tab Bug Fixes

## Introduction

Two bugs in the Practice tab degrade usability on real devices. First, once the keyboard opens there is no way to dismiss it — the user is stuck in text-entry mode. Second, in dark mode the `TextField` placeholder text ("Type your next line...") is invisible because the input box background is hardcoded to a light cream colour while iOS renders the placeholder in a colour that blends into it. Both fixes are isolated to `PracticeView.swift` and `Theme.swift`.

## Goals

- Users can dismiss the keyboard by tapping anywhere outside the input bar or by scrolling up through the message list.
- The placeholder text and typed text are legible in both light and dark mode without changing the overall visual identity.
- No regressions to the existing chat bubble layout, input bar height, or tone rail.

## User Stories

### US-01-01: Dismiss keyboard by tapping outside the input bar
**Description:** As a user, I want to tap anywhere on the message list to dismiss the keyboard so I can read the full conversation without the keyboard blocking half the screen.

**Acceptance Criteria:**
- [ ] Tapping on any part of the `ScrollView` area (message list, header, rescue rail) dismisses the keyboard.
- [ ] The `@FocusState var isInputFocused` is set to `false` when the tap lands outside the `inputBar`.
- [ ] A `.onTapGesture { isInputFocused = false }` (or equivalent) is attached to the `ScrollView` or its container.
- [ ] The gesture does not interfere with tapping rescue-prompt chips (those have their own `Button` gesture which takes priority).
- [ ] Typecheck passes.

### US-01-02: Dismiss keyboard by scrolling the message list
**Description:** As a user, I want the keyboard to slide away as I scroll up through messages so reading history feels natural.

**Acceptance Criteria:**
- [ ] `.scrollDismissesKeyboard(.interactively)` is applied to the `ScrollView` in `PracticeView`.
- [ ] Dragging the message list upward begins dismissing the keyboard immediately and proportionally.
- [ ] Releasing mid-drag snaps the keyboard fully open or fully closed depending on velocity (default iOS behaviour).
- [ ] Typecheck passes.

### US-01-03: Fix input box visibility in dark mode
**Description:** As a user in dark mode, I want the text input box to have a readable background so I can see the placeholder and what I am typing.

**Acceptance Criteria:**
- [ ] The `TextField` background in `inputBar` uses a system-adaptive colour (`Color(.secondarySystemBackground)`) instead of the hardcoded `TicketPalette.paper`.
- [ ] In light mode the input box still appears as a warm off-white surface (visually similar to before).
- [ ] In dark mode the input box appears as a visible dark surface with the placeholder text clearly legible.
- [ ] The send button (`Circle().fill(TicketPalette.mintDeep)`) is unchanged.
- [ ] The overall `inputBar` background strip (`TicketPalette.paper.opacity(0.92)`) is updated to `Color(.systemBackground).opacity(0.96)` so it also adapts in dark mode.
- [ ] Typecheck passes.

## Functional Requirements

- FR-1: `ScrollView` in `PracticeView.body` must carry `.scrollDismissesKeyboard(.interactively)`.
- FR-2: The outer `VStack` (or the `ScrollView`'s content container) must carry `.onTapGesture { isInputFocused = false }` with `.simultaneousGesture` if needed to avoid blocking child interactions.
- FR-3: The `TextField` background `RoundedRectangle` fill changes from `TicketPalette.paper` to `Color(.secondarySystemBackground)`.
- FR-4: The `inputBar`'s background `Rectangle` fill changes from `TicketPalette.paper.opacity(0.92)` to `Color(.systemBackground).opacity(0.96)`.
- FR-5: No other views (Today, Scenes, Saved) are modified in this PRD.

## Non-Goals

- No styling changes to chat bubbles or the rescue rail.
- No changes to how practice sessions start or how messages are sent.
- No changes to dark mode appearance of any other tab.

## Design Considerations

- `Color(.secondarySystemBackground)` is `#F2F2F7` in light mode and `#1C1C1E` in dark mode — both are standard iOS surface colours.
- The `.scrollDismissesKeyboard(.interactively)` modifier requires iOS 16+. The app already targets a modern iOS version (SwiftUI `@FocusState` requires iOS 15+), so this is safe.
- Using `.simultaneousGesture(TapGesture().onEnded { isInputFocused = false })` on the `ScrollView` ensures the tap-to-dismiss does not swallow taps on buttons inside the scroll area.

## Technical Considerations

- The `@FocusState` variable `isInputFocused` already exists in `PracticeView` — no new state needed.
- `Color(.secondarySystemBackground)` is a `UIColor`-bridged adaptive colour; it requires no `@Environment(\.colorScheme)` check.

## Success Metrics

- On a device or simulator with dark mode enabled, the placeholder "Type your next line..." is visible without any extra steps.
- A user can open the keyboard, read a message, and dismiss the keyboard without touching the send or text field area.

## Open Questions

- None.
