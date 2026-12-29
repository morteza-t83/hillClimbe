# Hill Climbe

A 2D Android driving game for the Mobile Programming assignment. The repository contains the default Flutter counter app, the data models, and the game design and architecture documents for team review.

## Development

Use **Flutter 3.47.7** (Dart 3.13.5), an Android SDK, JDK 17, and an Android device or emulator. Both workflows read the Flutter version from `pubspec.yaml`.

```sh
flutter pub get
flutter run
flutter analyze
flutter test
flutter build apk --release
```

See the [documentation index](docs/README.md) for setup, requirements, and module documentation. Team members and their contributions should be recorded here before submission.

## GitHub Actions

| Workflow | Trigger | Result |
| --- | --- | --- |
| CI | Pull request targeting `master` | Installs dependencies, runs analysis and tests. |
| CI | Push to `master` | Runs the same checks, then builds and uploads the Android APK if they pass. |
| Release (CD) | Push to `master`, once enabled | Uses semantic-release to determine whether a release is due and publish it if its checks and APK build pass. |

Open the repository’s **Actions** tab, choose **CI** or **Release**, and select a run. Open the job to view analysis, test, and build logs. Download **android-ci-apk** or **android-release-apk** under **Artifacts** and extract the ZIP to get the APK. For a versioned APK, open the repository’s **Releases** page, select its version tag, and download the **Android APK** (`app-release.apk`) under **Assets**. CD uploads that same versioned APK as **android-release-apk**.

## Automatic releases

Use Conventional Commit messages in the history that reaches `master`. If you squash merge, use the Conventional Commit message for the resulting commit. After the first release, `fix` increments the patch version and `feat` increments the minor version. A commit marked with `!` or a `BREAKING CHANGE:` footer increments the major version. Other commit types have no version effect. With no earlier version tag, semantic-release starts at `v1.0.0` when it first finds a release-worthy change.

CD serializes releases and checks out the triggering commit. When a release is due, semantic-release generates notes from Conventional Commits with the version, date, and changes for both `CHANGELOG.md` and the GitHub Release. The Git plugin commits only that file directly to `master` as `chore(release)` with `[skip ci]`, the release automation exception to the usual pull request rule.

CD analyzes, tests, and builds the APK before updating `CHANGELOG.md`, committing the changelog, tagging, and publishing to GitHub. Flutter uses the calculated version as Android’s version name and the CD run number as its version code. A failed check or build stops the changelog commit, tagging, and GitHub publication. A push with no release-worthy changes skips the changelog commit, release build, and publication.

### Initial CD status and activation

GitHub stores the disabled status outside the repository. When **Release** first appears in **Actions**, select **Release → ⋯ → Disable workflow**, or run `gh workflow disable cd.yml` in the GitHub clone with a maintainer account. The first push that registers the workflow can already queue a run. Monitor that push and cancel any Release run immediately because disabling the workflow leaves existing runs active. [GitHub workflow controls](https://docs.github.com/en/actions/how-tos/manage-workflow-runs/disable-and-enable-workflows)

Before activation, ensure the release identity can push to `master`, create version tags, and publish GitHub Releases. If branch rules block the built-in `GITHUB_TOKEN`, configure the `RELEASE_TOKEN` Actions secret with a token for a dedicated release identity with repository contents write access. Grant only that identity the required direct-push bypass on the `master` rules, including required PR and status-check rules if they apply. In a ruleset, use **Always allow** for this identity because the changelog commit is pushed directly. Keep the review and CI requirements for team changes. [GitHub ruleset configuration](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-rulesets/creating-rulesets-for-a-repository)

When the team is ready, open **Actions → Release → Enable workflow**, or run `gh workflow enable cd.yml`. The next push to `master` evaluates all commits since the last version tag.

For submission, publish at least two releases and give the TA access to the repository, both releases, and their workflow runs. Submit the repository URL, the final release URL, and its successful CD run URL.
