# CurseForge audit

Every change made to this project's CurseForge pages through the browser: the plan, the backup, the approvals, what was done and the review. Append only; entries are kept at least 2 weeks (wow-mod-seo `references/curseforge-ui.md` §5).

## 2026-12-19: gallery, description and listing settings (plan section 15)

- **Plan:** CurseForge update plan page, section 15 (project 1838986):
  - 15.1.1 delete gallery image `after-png.png`
  - 15.1.2 delete gallery image `before-png.png`
  - 15.1.3 delete gallery image `mob-png.png`
  - 15.1.4 delete gallery image `settings-png.png`
  - 15.1.5 delete gallery image `shift-png.png`
  - 15.1.6 delete gallery image `supported-png.png`
  - 15.2.1 upload `01 - keys.gif`: title "Holding Ctrl, Alt and Shift over an item, alone and together", caption "Hold one key or several to show their blocks (Ctrl: IDs, Alt: sources, Shift: prices and professions); let go and they hide again."
  - 15.2.2 upload `02 - before-after.png`: title "The same item tooltip without TipTrim and with it", caption "The same item tooltip without TipTrim (left) and with it, no key held (right).", featured
  - 15.2.3 upload `03 - shift.png`: title "Holding Shift shows the price blocks", caption "Holding Shift shows the price blocks."
  - 15.2.4 upload `04 - mob.png`: title "A mob tooltip: basic lines and quest progress", caption "A mob tooltip keeps its basic lines and your quest progress."
  - 15.2.5 upload `05 - settings.png`: title "The settings window", caption "The settings window: drag blocks between keys."
  - 15.2.6 upload `06 - supported.png`: title "The Supported addons tab", caption "The Supported addons tab."
  - 15.2.7 upload `07 - duplicates.png`: title "The Duplicates tab: which addons add lines to each block", caption "The Duplicates tab: which addons add lines to each block (here the tour's made-up addons); untick one to hide its lines there."
  - 15.2.8 upload `08 - tour.png`: title "The demo tour (/trim demo)", caption "/trim demo walks through every feature in the real tooltip and settings window."
  - 15.4.1 Name: TipTrim -> TipTrim: Cleaner Tooltips (the TOC's Title)
  - 15.4.2 Summary: replace the live one with: Cleans up item tooltips crowded by other addons: they look like the game's own, and each kind of extra line waits for a Ctrl, Alt or Shift key.
  - 15.4.3 Categories: keep main Tooltip; add Auction & Economy and Bags & Inventory as additional categories (live: Tooltip only)
- **Approved:** No Proceed click for this section; every row was approved in chat on 2026-12-19: "Ok all are approved, run them all then give me the validation page".
- **Backup:** `docs/curseforge-backup/2026-12-19/`: the live description, gallery (images, titles, captions, featured), relations and general settings as read at 20:00 UTC, before any change.
- **Done (2026-12-19, after the backup above; finished by 20:10 UTC):** signed in and on project 1838986 checked first; then:
  - 15.1.1-15.1.6 deleted 6
  - 15.2.1-15.2.8 uploaded 8; titles, captions, featured (02 only) read back
  - 15.4.1 name now TipTrim: Cleaner Tooltips (slug stays tiptrim); reload shows it
  - 15.4.2 summary saved; reload shows it
  - 15.4.3 main Tooltip kept; Auction & Economy and Bags & Inventory added; reload shows both
- **Not done:** nothing skipped.
- **Validation:** pending: the validation page, checked in incognito.

## 2026-12-20: GitHub social link and source (plan section 16)

- **Plan:** CurseForge update plan page, section 16 "GitHub links" (project 1838986): General → Social Links → Add Socials → Github: https://github.com/MatthewSokol/TipTrim; Source → Source Code: GitHub, https://github.com/MatthewSokol/TipTrim; Automatic Packaging stays "No automatic packaging". The repo was private; it was made public 2026-12-20 on the user's go-ahead in chat ("Yes, make public"), after a privacy scan of its files, full history, issues, PRs and every committed image (Windows OCR) found no real names, emails, paths or secrets.
- **Approved:** all 15 rows of section 16 ticked and "Proceed with UI driven update" clicked 2026-12-20 17:58 UTC (ticked content matched each row's hash).
- **Backup:** `docs/curseforge-backup/2026-12-20/links.json`: social links and source settings as read at 17:58 UTC, before the change (no social links; source not public).
- **Done (2026-12-20, finished by 18:07 UTC):** sign-in checked first; social link added and General saved ("Changes saved successfully"); source set to GitHub with the repo URL and saved. Read back: social link GitHub (type 13) https://github.com/MatthewSokol/TipTrim; source host GitHub, https://github.com/MatthewSokol/TipTrim, no automatic packaging.
- **Not done:** nothing.
- **Validation:** pending: the validation page, checked in incognito.

## 2027-01-02: description and LagLens relation (project 1838986)

- **Plan:** https://claude.ai/artifact/7HSTQCUjorZvWipuGTATEA, rows 2.1, 2.2:
  - 2.1 replace the description
  - 2.2 LagLens (1888231) as an Optional Dependency by default
- **Approved:** every row ticked and "Proceed with UI driven update" clicked 2027-01-02 02:16:05 UTC; what was ticked matched each row.
- **Backup:** `docs/curseforge-backup/2027-01-02/`: description, summary, relations and newest files, read 02:16:59 UTC, before any change.
- **Done (project id and sign-in checked first):**
  - 2.1 description saved and read back 02:24:07 UTC: 1894 words the same as `docs/curseforge-description.md` at 0ccfd24, 10 headings, 8 pictures, no missing links.
  - 2.2 saved and read back 02:24:46 UTC. The 1.0.1 file already had it.
- **Not done:** nothing.
- **Public pages:** at 02:32 UTC, signed out, the description matched word for word and the relations page listed the new ones.
- **Validation:** https://claude.ai/artifact/PixM95DRUgK2aeUt25GbRp, section 3, pending the user's check.
