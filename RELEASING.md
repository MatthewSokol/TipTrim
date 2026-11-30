# Releasing TipTrim

A pushed `vX.Y.Z` tag on main runs the Release workflow (`.github/workflows/release.yml`): tests, the zip
(`package.ps1`), its check, then the upload to CurseForge (project in the TOC's `X-Curse-Project-ID`). Settings:
secret `CF_API_KEY` (your CurseForge API token, added by you), variables `CF_GAME_VERSION` (1.60.1) and
`CF_RELEASE_TYPE` (beta).

**Beta, then promote:** every candidate ships as a **Beta** (`CF_RELEASE_TYPE` stays `beta`), pushed by Claude once
its beta rows pass (your standing OK, unless the check shows a blocking bug). A Beta reaches only players who opt
in (CurseForge app or WowUp: the addon's release type or channel set to Beta). After each upload the workflow makes
a GitHub prerelease for the tag with the zip and a `CurseForge file: <id>` line, since CurseForge's API can't list
a project's files. **Promoting** that Beta to Release needs your go-ahead, and keeps the same file and version:
`gh workflow run promote.yml -f version=x.y.z -f dry_run=false` (`.github/workflows/promote.yml`) finds the id in
the GitHub release, switches the CurseForge file to Release (`tools/cf-promote.js`, the upload API's
`update-file`) and marks the GitHub release as a full release. Its default dry run only finds the id and checks the
token. TipTrim's first full release is 1.0.0.
