# Banner falls back to another screen when eDP-1 is fullscreen

## Status

accepted; amends ADR-0005, ADR-0009 and ADR-0012.

## Context

The Banner was pinned to eDP-1, and its overlay window hid whenever eDP-1's
active workspace held a fullscreen window. On the user's two-monitor setup
that meant arrivals disappeared while the laptop screen was fullscreen, even
though the other monitor had room to show them and its auto-hide bar could
be revealed.

## Decision

- eDP-1 remains the primary Banner screen while its active workspace is not
  fullscreen. When eDP-1 is fullscreen, the Banner picks another connected
  screen that is not fullscreen: the focused one first, otherwise the first
  connected non-fullscreen screen other than eDP-1. With no eligible screen
  the Banner state still runs invisibly as before.
- The target screen is selected when a banner session starts and kept for
  that session, so toggling fullscreen mid-banner never teleports an active
  animation.
- Before the Banner animation begins on a screen whose auto-hide bar is
  hidden, the bar is force-revealed and the Banner waits for the bar's
  slide-down animation to settle at y = 0. `Bar.qml` publishes its settled
  state through `Panels`; a banner already past the reveal starts at once.
- The fallback screen keeps its existing floating/auto-hide bar styling, but
  every bar window reserves the Banner expansion headroom and participates in
  the same lobe/merge wiring through `Notifs.bannerScreen`. `Banner.qml`
  itself runs unchanged, so the merge, expansion and retreat timings match
  eDP-1.
- Panel suppression is scoped to the active Banner screen: center panels on
  that screen suppress and the notifications panel there acknowledges, while
  side panels keep their old non-suppressing behavior.

## Consequences

- `Notifs.bannerScreen` and `Notifs.bannerPending` are the single source of
  truth for which screen hosts the Banner and whether its bar is still
  sliding down; Bar, Clock, Notifications, BannerWindow and Banner no longer
  hardcode eDP-1.
- The test seams follow the active Banner screen: `bannerState` reports
  `screen`/`pending`, and `bannerShot`/`bannerInvoke` target it instead of
  always using eDP-1.
- ADR-0009's eDP-1-only notification merge rule now applies to whichever
  screen hosts the Banner; other screens still only wiggle the bell.
