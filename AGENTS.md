# Working on Xcodeproj

Xcodeproj reads and writes Xcode projects, workspaces, schemes and xcconfig files. [Nanaimo](https://github.com/fastlane/Nanaimo) parses and writes the underlying property list format.

## Checks

CI runs these, run them before pushing:

- `COCOAPODS_CI_TASKS=SPEC bundle exec rake spec:all`: the specs, on Ruby 2.7 and later
- `COCOAPODS_CI_TASKS=LINT bundle exec rake spec:all`: RuboCop, on Ruby 2.7

## Rules

- When Xcodeproj and Xcode write a project differently, follow [docs/XcodeFormat.md](docs/XcodeFormat.md). Check what Xcode does, don't guess.
- A fix comes with a spec that fails without it.
- One concern per pull request.
- Release notes are made from pull request titles: write the title for users, and don't edit `CHANGELOG.md`.
