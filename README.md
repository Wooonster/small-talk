# Smalltalk iOS MVP

Smalltalk is a SwiftUI iOS app prototype built around a ticket-style card interaction for low-pressure social openers. The current MVP includes:

- A `Today` tab with a flippable small talk card and swipe navigation
- A `Scenes` tab for browsing topic cards by context
- A `Practice` tab backed by a mock conversation provider
- A `Saved` tab for bookmarks, recent cards, and recent practice

## Project notes

- The repository was bootstrapped manually from an empty folder because `xcodegen` and `tuist` were not available in the environment.
- The current machine only has Apple Command Line Tools active, so `xcodebuild` cannot run until full Xcode is selected.
- The app persists bookmarks and recent activity locally with `UserDefaults`.

## Open in Xcode

1. Install or select full Xcode.
2. Open `/Users/wonster/Documents/VibeCoding/smalltalk/Smalltalk.xcodeproj`.
3. Choose an iPhone simulator and run.
