# Crownhead (working name)

Chess and checkers for iPhone and iPad, written in Swift and SwiftUI. The app
works fully offline and collects nothing.

- Play the computer at five levels, or another person on the same device.
- Campaign: chapters of lessons, puzzles, and ranked games. Results move a rating
  for each game, and ratings earn seven ranks, from Newcomer to Grand Champion.
- Coach: tap the light bulb for a strong move and the reason for it.
- How to play: 26 short lessons on the rules of both games, forks, and simple
  endgames, all tried out on the board.
- Training ground: eleven famous plays, each with a lesson on how to win with it,
  a lesson on how to stop it, and new positions where you judge whether it works.
- Puzzles: 24 for each game, in three difficulties.
- Light and dark mode, and eleven sets of boards and pieces that can be mixed.

## Code

- `App/`: the SwiftUI app
- `Packages/GameCore/`: rules, engines, coach, guides, lessons, and puzzles in pure
  Swift, with tests
- `UITests/`: play-throughs of the real interface

Guides, lessons, puzzles, and campaign chapters are JSON files in
`Packages/GameCore/Sources/GameCore/Resources`. The tests replay every line and
prove what each one claims, so run them after any change.

Open `ChessCheckers.xcodeproj` in Xcode 16 or later to run the app. To run the
core tests on a Mac or Linux:

```bash
swift test -c release -Xswiftc -enable-testing --package-path Packages/GameCore
```

GitHub builds the app and runs the tests on every push, but only while the
repository is public, because Mac builds in private repositories can cost money.

See `APP_STORE.md` for what is left to do before release.
