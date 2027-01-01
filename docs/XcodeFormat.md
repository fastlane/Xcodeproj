# Writing projects as Xcode does

Xcode's project format is not documented, so the reference is what Xcode writes. The goal: a project saved by Xcode does not change when Xcodeproj opens and saves it.

## Compare with Xcode

On a Mac with Xcode:

```sh
bundle exec script/compare_with_xcode path/to/Project.xcodeproj
DEVELOPER_DIR=/Applications/Xcode-16.0.0.app/Contents/Developer bundle exec script/compare_with_xcode path/to/Project.xcodeproj
```

It makes Xcode save a copy of the project, then shows:

1. What Xcode changed in the project. For a project written by Xcodeproj, these are our differences with Xcode.
2. What Xcodeproj changes in the file saved by Xcode. This should be nothing.

It copies the whole folder that contains the project, so put the project in a small one. Xcode resolves Swift packages first, which may need network access.

To test an attribute, write a small project with Xcodeproj, set the attribute, and run the script on it.

## Get reliable answers

- **Use a real save.** The script runs `xcodebuild -importLocalizations`, which saves the project as the app does. `xcodebuild -convert-project` (recent versions only) is not equivalent: it removed `productSettingsXML`, which a save keeps.
- **Try an old and a recent Xcode, and several `objectVersion` values.** Some rules depend on them: for example, `attributesByRelativePath` is written on one line from `objectVersion` 77. Xcode may change `objectVersion` when it saves, so check the one the script prints.
- **Use realistic values, and change one thing at a time.** Xcode writes line breaks as they are in strings of about 5 characters or fewer, and as `\n` in longer ones. A test with `"a\nb"` suggests a rule that real scripts don't follow.
- **Check where a value is used.** Xcode keeps `productSettingsXML` on a `PBXLegacyTarget` and removes it from a `PBXNativeTarget`.

## Fix the difference

| Difference | Where |
|---|---|
| Quotes, escaping, line breaks, indentation, order of keys | [Nanaimo](https://github.com/fastlane/Nanaimo) |
| Attributes, comments, default values, what is removed with an object | Xcodeproj |

- An attribute Xcodeproj doesn't know is **lost on save**, with only a warning. Declare it in the class of the object, in `lib/xcodeproj/project/object/`.
- Keep the file Xcode saved as evidence. In Nanaimo, add it to `spec/fixtures/`: every project there must be written exactly as it was read. In Xcodeproj, write a spec for the rule.
- Name the Xcode versions you tried in the pull request.
