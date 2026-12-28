# Development Guide

## Project References

- The [assignment](docs/assignment.md) is the authoritative source of requirements. Preserve it as the original reference.
- The [product specification](docs/spec.md) records game behavior, bonus scope, and open decisions.
- The [architecture](docs/architecture.md) describes folder responsibilities, persistence, and the testing strategy.
- The [glossary](GLOSSARY.md) defines game terminology.

The project is in the design phase. Begin implementation only when the team requests it. Keep open decisions marked as open until the team agrees on them.

## Collaboration

- Use `master` as the default branch. Create short-lived working branches from `master` and merge changes into `master` through pull requests.
- Direct commits and direct pushes to `master` are prohibited.
- Name branches `<type>/<short-description>`. The only supported types are `feature`, `fix`, and `chore`. Examples include `feature/vehicle-selection`, `fix/duplicate-purchase`, and `chore/configure-ci`.
- Follow Conventional Commits for commit messages. The usual format is `<type>(<optional scope>): <description>`. Examples include `feat(shop): add paint preview`, `fix: preserve coins on restart`, and `chore: configure CI`. Use `feature` for feature branches and `feat` for feature commits.
- Follow Semantic Versioning and use Conventional Commits to support automatic versioning and releases.
- Before merging, CI must pass and at least one teammate must review the change. Record each team member's contributions and responsibilities in the README.

## Development and Testing

- Follow the folder responsibilities and profile storage rules in [docs/architecture.md](docs/architecture.md).
- Follow SOLID principles and maintain separation of concerns.
- Prefer readable, maintainable, and testable code.
- Prefer self-documenting code over comments.
- Use meaningful and descriptive names for files, directories, classes, functions, methods, and variables.
- Avoid comments that merely repeat what the code already expresses.
- Use comments only when necessary to explain non-obvious reasoning, constraints, or technical workarounds.
- Avoid overengineering, unnecessary abstractions, and premature optimization.
- Keep documentation consistent with the implementation and agreed decisions.
- Cover success and failure cases for purchases and progression changes. Follow the [testing strategy](docs/architecture.md#testing-and-delivery-strategy).
- When changing the interface, account for Persian text and right-to-left layout, English left-to-right layout, and persistence of the selected language.
- Document the purpose of dependencies and the sources and licenses of assets. Keep credentials and sensitive information out of code, the repository, and logs.

Once the Flutter project exists, run these commands from the repository root. Record the Flutter version and any project-specific commands in the README.

```sh
flutter pub get
flutter run
flutter test
flutter build apk --release
```

## Releases and Submission

- Publish at least two GitHub Releases. Build the intermediate and final versions from version tags.
- Tests must pass on the commit identified by each tag before CI builds that version and attaches the APK to its release. The APK must also be available as a CI artifact. If tests fail, stop the build and release steps for that run.
- Each release includes release notes, a version tag, and the corresponding APK. Record changes with the release date and version number in `CHANGELOG.md`.
- For submission, provide links to the repository, the final release, and the successful CI/CD run for that version. The TA must have access to the repository, both releases, and the CI results. Follow the publication and access restrictions in the assignment.
- To complete the deliverables, add `README.md`, `CHANGELOG.md`, `LICENSE`, the workflow file, `docs/README.md`, `docs/setup.md`, and separate documentation for each module. Include the Flutter version, run, test, and build commands, APK download instructions, and instructions for viewing the pipeline in the README.
- Maintain the repository development guide in the root `AGENTS.md`.
