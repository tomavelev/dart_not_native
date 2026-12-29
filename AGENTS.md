# Pull request verification

For every pull request, run `./tool/verify.sh --ios` on macOS against the latest
PR commit before recommending a merge. See TESTING.md for setup. Report the
commit and result. If the build cannot run, mark iOS unverified. Repeat after
new commits. GitHub Actions covers Android only in the native workflow.
