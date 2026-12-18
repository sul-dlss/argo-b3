---
title: Add, replace, or remove files and edit Resources
summary: Change a deposited item's files and structure in manage files - add, replace, or delete files, reorder and edit Resources, update labels, or use a structural or labels spreadsheet - then save as a draft or deposit.
section: Change a deposited item
position: 2
---

You need permission to edit the item. Your changes are Unsaved Changes until you save them as a draft or deposit; saving opens a new version if one isn't already open.

## Open manage files

1. On the item's page, click `Edit files and structure` (in the status box, or on the `Files` or `Structure` tab). It is disabled while the item is depositing or accessioning.
2. Manage files has four steps, shown at the top: `Item details`, `Add and edit files`, `Structure files`, and `Deposit`. Move between them with `Next` and `Previous`. It opens on `Add and edit files`.

## Add files

1. On `Add and edit files`, under `Select how to upload files`, choose:
   - `Select files from computer`: drag files onto the page or click `Select files to upload` (up to 10GB or 25,000 files).
   - `Globus`: click `Create Globus link`, then `Open Globus`, transfer the files, and click `Discover files`.
   - `Select files from mount`: choose a `Mount path` and click `Discover files`.
2. Click `Next`. If the item already has Resources, choose `Append files to structure` (adds only the new files) or `Rebuild structure` (replaces all Resources, losing label, order, and file setting changes).

## Replace or delete a file

- To delete a file, click its trash icon in the `Files` list on `Add and edit files`. A Resource left with no files is deleted too.
- To replace a file, delete it, then add the new file with the same name.
- `Delete all files and resources` (on `Structure files`) removes everything.

## Edit Resources

On `Structure files`:

- Reorder with the up and down arrows on each Resource.
- Click a Resource's pencil to change its `Resource type` and `Label`, change its files' settings (see [Hide files or set access for individual files](hide-files-and-file-access.md)), remove files from it, or add files with `Add files to resource`. Click `Save`.
- Delete a Resource with its trash icon.
- After reordering, click `Update labels if you reordered resources` to renumber labels such as "Page 3".
- `Clear and structure files again` rebuilds all Resources with the content type's model.

## Use a spreadsheet

On `Structure files`, open `Use a spreadsheet`:

- Download the current `Structural metadata CSV` or `Labels CSV`.
- To upload, choose `Structural metadata CSV` or `Labels CSV` under `Upload`, choose the file, and click `Structure files`.
  - A labels CSV only changes the labels of the Resources it lists, matched by sequence.
  - A structural CSV replaces all Resources and files. Check `Allow files to be deleted` to delete files it leaves out.

For many items, use the `Export structural metadata` and `Import structural metadata` bulk actions (see [Run a bulk action](bulk-actions.md)). The import can reorder, regroup, change, or remove files, but not add them. The item page's `Download structural metadata` button downloads one item's structural CSV.

## Save or deposit

- `Save as draft` stages your changes and keeps the version open.
- On the `Deposit` step, enter a `Version description`, if asked `Do you want to keep the previous version accessible as a public version?`, choose `Yes` or `No` (not asked for dark items), optionally add `Additional recipients`, and click `Deposit`.
- `Cancel` discards your Unsaved Changes (not changes already saved as a draft).
- `Discard draft` deletes the open version and every change since the last deposit, including added files.

## Notes

- `Next`, `Save as draft`, and `Deposit` are disabled while files are uploading or while some files aren't in a Resource.
- If the structure isn't valid for the content type (e.g., a book with no images), the errors are shown on `Structure files` and depositing is blocked until they are fixed.
- While files are being staged, discovered, or structured, other changes are refused; try again when that finishes.
