# Contributing to Dart Not Native

## Find or propose work

Search [open and closed issues](https://github.com/tomavelev/dart_not_native/issues?q=is%3Aissue)
before opening a new one. Use the [board](https://github.com/users/tomavelev/projects/1/views/2)
to find work in **Ready**. Comment on the issue you plan to tackle so others
can coordinate with you.

For a new issue, describe the current behavior, the expected result and the
affected platforms. Include a small reproduction for a bug. Add a checklist
of observable acceptance criteria and a way to test each one. Use synthetic
data and remove private information from logs and screenshots.

## Triage and progress

Maintainers add the issue to **Dart Not Native — Roadmap** using the issue’s
Projects field. Keep one card per issue and link its pull requests.

| Status | When to use it |
| --- | --- |
| Backlog | The issue needs triage or is awaiting prioritization. |
| Ready | The scope and verification steps are clear and someone can start. |
| In Progress | Someone has picked up the work. |
| In Review | A PR or verification report is ready for review. |
| Done | The issue has been closed. |

Choose one priority. **P0** is an immediate blocker, **P1** is next in line,
**P2** is planned work and **P3** is longer term. Add a type, an area and
any relevant platform labels. Use [milestones](https://github.com/tomavelev/dart_not_native/milestones)
for proposed release scope. **Future** has no target release.

## Submit and verify

1. Branch from current `main` and keep the change focused on the issue.
2. Follow [Testing](TESTING.md). Record the revision, commands and results.
   For device work, include the OS and distinguish physical hardware from
   an emulator or simulator. Identify any checks you could not run.
3. Put `Closes #123` in the PR description when the change completes issue
   123. A merge into the default branch closes it. Use `Refs #123` for
   partial work so the issue stays open.
4. For verification without code changes, post the results on the issue
   and link any defects. Close it once the acceptance criteria are met.

Update the affected guides when behavior changes. Keep the backlog and
progress reports on GitHub. The [historical notes](docs/history/TODO.md)
are a fixed record.
