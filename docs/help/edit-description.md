---
title: Edit an item's title and description
summary: Change an item's source ID, FOLIO links, or description (including its title) with the edit item form or a description spreadsheet, for one item or many, then deposit the change.
section: Change a deposited item
position: 1
---

You need permission to edit the item. Editing a deposited item opens a new version, making a Draft; the change is public only once you deposit it.

## Edit one item

1. Open the item's page (see [Find an object](find-an-object.md)).
2. In the status box, click `Edit item`. (The `Edit description` pencil beside `Identifiers` opens the same form.) The button is disabled while the item is depositing or accessioning.
3. On the `Description` tab you can change the `Source ID`, the `FOLIO Instance HRID`, `Refresh on deposit`, `Additional FOLIO Instance HRIDs`, `Barcode`, and serials (`Part label`, `Sort key`).
4. To change the title or other descriptive metadata, use a description spreadsheet:
   1. Click `Download description spreadsheet` (above the `Upload description spreadsheet` field). You can also click `Download description` in the `Actions` list on the item's page.
   2. Edit the spreadsheet (e.g., the title column). Keep it to the one row for this item.
   3. Choose the edited file in `Upload description spreadsheet`.
5. Save:
   - `Save as draft` saves the changes and returns to the item's page, where the `Description preview` tab shows them. The status box shows `Deposited, in draft`.
   - Or go to the `Deposit` tab, enter a `Version description`, optionally choose `Additional recipients` to notify, and click `Deposit`.

## Deposit a saved Draft

1. On the item's page, click `Deposit` in the status box.
2. Enter a `Version description` and, optionally, `Additional recipients`.
3. Click `Deposit`.

If files have unsaved changes, `Deposit` is disabled here; deposit from `Edit files and structure` instead (see [Add, replace, or remove files](manage-files.md)).

## Edit the description of many items

Use the bulk actions under `Manage descriptive metadata` in the `Bulk actions` menu (see [Run a bulk action](bulk-actions.md) for choosing objects and reading the log):

1. `Download descriptive metadata spreadsheet`: choose the items; when the bulk action finishes, download the spreadsheet from its page.
2. Edit the spreadsheet. It must have a druid column followed by descriptive metadata columns.
3. Optional: `Validate descriptive metadata spreadsheet` checks the spreadsheet without changing anything.
4. `Upload descriptive metadata spreadsheet`: choose the file in `Upload a CSV or Excel file`. Leave `Deposit objects once action is complete` checked to deposit each changed item, or uncheck it to leave them as Drafts for more edits.

## Notes

- A spreadsheet can't be uploaded while `Refresh on deposit` is checked, since the description then comes from FOLIO. See [Refresh from FOLIO](refresh-from-folio.md).
- The Draft can be discarded with `Discard draft`, which deletes all changes since the last version, including added files.
- If the form says the item was changed since you opened it, someone else saved it first: review the current values and make your changes again.
