---
title: Hide files or set access for individual files
summary: Unpublish files you don't want shown (e.g., blank pages), choose which files are preserved, and set File Access file by file; how changing the object's access affects its files.
section: Change a deposited item
position: 3
---

You need permission to edit the item. These changes are made in manage files and take effect when you deposit.

## Change one file's settings

1. On the item's page, click `Edit files and structure`.
2. Go to the `Structure files` step (click `Next` until you reach it).
3. Click the pencil on the Resource holding the file.
4. In the file's row, set:
   - `Publish`: uncheck to hide the file from PURL and stop shelving it (e.g., blank backs of pages). For web archive binary items, `Shelve` is a separate column.
   - `Preserve`: whether the file is kept in Preservation. A file must be published, preserved, or both.
   - `View`, `Download`, and `Location`: the file's File Access. Files can't be citation-only.
   - `Role`, `Language`, and `Accessible` (corrected for accessibility) if needed.
5. Click `Save`, then `Save as draft` or deposit from the `Deposit` step (see [Add, replace, or remove files](manage-files.md)).

To set many files at once, download the `Structural metadata CSV` under `Use a spreadsheet`, edit its access and publish/preserve columns, and upload it, or use the `Import structural metadata` bulk action for many items.

## When the object's access changes

When you change the item's access (on the edit item form's `APO, collection, rights` tab, or in `Access settings` on the `Item details` step of manage files), `Overwrite file-level rights` decides whether every file gets the new access:

- Checked (the default): if the access changed, every file's access is set to match. Citation-only becomes dark for files.
- Unchecked: files keep their own access.

See [Change access and set embargoes](access-and-embargoes.md).

## Dark items

- When the item is dark, its files are always made dark and are unpublished, whatever `Overwrite file-level rights` says. A file that is then neither preserved, shelved, nor published (e.g., a derivative) is removed, along with any Resource it empties.
- Making an item dark removes it from PURL when it is deposited.
- Changing the item back from dark doesn't publish or shelve its files again; turn `Publish` back on for the files you want shown.

## Notes

- Unpublishing a file doesn't delete it from Preservation if it is preserved.
- Checking `Preserve` for a shelved file that wasn't preserved copies it from Stacks into Preservation when deposited.
