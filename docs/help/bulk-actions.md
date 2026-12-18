---
title: Run a bulk action and read its log
summary: Run an operation on many objects at once, chosen from a search or a list of druids, and check its results.
section: Getting started
position: 3
---

## Run a bulk action

1. Choose the bulk action, either:
   - from search results: search for the objects, then click `Bulk actions` above the results and choose the action. The form then offers that search as its source.
   - from the header: click `Bulk actions` and choose the action (or open the `Bulk actions menu` page, which lists them all with a short description).
2. Under `Select source of items for bulk action`, choose:
   - `From last search`: the objects of your most recent search (the form shows how many, with example druids). Disabled if you haven't searched.
   - `From druid list`: enter druids separated by spaces or new lines, with or without the "druid:" prefix.

   Some bulk actions instead ask you to `Upload a CSV or Excel file`; its columns are described on that bulk action's form.
3. Fill in the action's own fields, if any.
4. Optionally, enter `Describe this bulk action`, to recognize it later in your history and in Notifications.
5. For actions that change objects in a new version, leave `Deposit objects once action is complete` checked to deposit each changed object when done, or uncheck it to keep the changes as Drafts for more edits.
6. Click `Submit`. You're taken to `Recent bulk actions`, where the action shows as `Processing`.

When it finishes, you get a Notification (`Bulk action finished` or `Bulk action finished with errors`).

## Read the results

1. Click `Bulk actions` in the header, then `Recent bulk actions`. You see your own bulk actions (admins see everyone's), and can filter by `Actions`, `Statuses`, and `Submitted date`.
2. The `Status` column shows `Processing`, `Completed`, `Completed with errors`, `Cancelling`, or `Cancelled`, and `Total / Success / Failed` shows the counts.
3. Click the action's name to open its page, which has:
   - the status and `Total / Success / Failed` counts
   - `Downloads`, for actions that produce files (e.g., a spreadsheet, tracking sheets)
   - tabs for `Successes` and `Errors` (the log, one line per object), and for some actions a table of the exported file

Each object is checked separately: if you lack permission to change (or, for exports, view) an object, or it can't be changed (e.g., it has an active workflow), that object fails with a message in `Errors` and the others continue.

## Notes

- `Clear` removes a finished bulk action, with its log and files, from your history.
- Only admins can `Cancel` a bulk action that is still running. Changes already made to objects are not undone.
- When a bulk action deposits objects, a further Notification (`Bulk-action deposits finished with errors`) tells you if any of those deposits later fail. See [Check whether a deposit is complete](check-deposit-status.md).

## Available bulk actions

Listed by section, as in the `Bulk actions` menu.

**`Perform actions`**
- `Manage release`: release objects to SearchWorks, EarthWorks, or search engines. See [Release](release.md).
- `Republish`: send objects' current state to PURL, SearchWorks, etc. again.
- `Reindex`: update objects in the search index.

**`Register and deposit`**
- `Register items`: register items from a spreadsheet. See [Register many items](register-multiple-items.md).
- `Redeposit`: deposit Drafts, or open and deposit a new version of objects that aren't Drafts.

**`Tags and reporting`**
- `Export tags` and `Import tags`: download or upload objects' tags as a spreadsheet. See [Add or change tags](tags.md).
- `Download tracking sheets`: PDF tracking sheets for digitization.
- `Download checksum report`: a spreadsheet of each file's checksums and size.
- `Download full Cocina JSON`: the objects' full metadata.

**`Modify objects`**
- `Add workflow`: start a specialized workflow.
- `Text extraction`: run OCR or speech-to-text. See [Run OCR or speech-to-text](text-extraction.md).
- `Purge`: delete registered objects that were never deposited.
- `Decommission` (admins only): retire deposited items.

**`Manage structural metadata`**
- `Update content type`: change items' content type. See [Change content type](change-content-type.md).
- `Export structural metadata` and `Import structural metadata`: download or upload objects' structure as a spreadsheet. See [Manage files](manage-files.md).
- `Update collections`: add items to or remove them from a collection. See [Collections and governing APO](collections-and-apo.md).
- `Create virtual object`: group objects into virtual objects. See [Create a virtual object](virtual-object.md).

**`Manage rights and administrative metadata`**
- `Update rights`, `Update license and rights statements`, `Manage embargo`, `Apply APO defaults`: change access, rights statements, and embargoes. See [Change access and set embargoes](access-and-embargoes.md).
- `Update governing APO`: move objects to a different APO. See [Collections and governing APO](collections-and-apo.md).
- `Update source ID`: change source IDs from a spreadsheet.

**`Manage descriptive metadata`**
- `Refresh metadata from FOLIO`: replace descriptions with ones from FOLIO records. See [Refresh from FOLIO](refresh-from-folio.md).
- `Download descriptive metadata spreadsheet`, `Validate descriptive metadata spreadsheet`, `Upload descriptive metadata spreadsheet`: edit descriptions in bulk. See [Edit the title and description](edit-description.md).
- `Export FOLIO instance HRIDs, barcodes and serials metadata` and `Import FOLIO instance HRIDs, barcodes and serials metadata`: download or upload those values as a spreadsheet.
- `Download descriptive metadata as MODS XML`.

**`Manage permissions`** (admins only)
- `Import read unrestricted workgroups` and `Import read restricted and edit permissions`: grant or revoke workgroup permissions from a CSV.
