# Crownhead (working name)

Chess and checkers for iPhone and iPad, written in Swift and SwiftUI. The app
works fully offline and collects nothing.

- `App/`: the SwiftUI app
- `Packages/GameCore/`: the rules of both games in pure Swift, with tests

Open `ChessCheckers.xcodeproj` in Xcode 16 or later to run the app. To run the
rules tests on a Mac or Linux:

```bash
swift test -c release --package-path Packages/GameCore
```

GitHub builds the app and runs the tests on every push, but only while the
repository is public, because Mac builds in private repositories can cost money.
