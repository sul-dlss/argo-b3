---
title: Change an item's content type
summary: Change one item's content type (and viewing direction) in manage files, or many items' content types and resource types with the Update content type bulk action.
section: Change a deposited item
position: 5
---

You need permission to edit the item. Changing the content type opens a new version (a Draft) and takes effect when deposited.

## One item

1. On the item's page, click the `Edit content type` pencil beside `Content type` in the `Overview`. Manage files opens on its `Item details` step.
2. Choose the new `Content type`. For books and images, also choose the `Viewing direction`.
3. Click `Next` to `Add and edit files`, then `Next` to `Structure files`.
4. Check the Resources against the new content type:
   - Errors for the new content type (e.g., a book with no images, or resource types it doesn't allow) are listed here and block depositing.
   - `Clear and structure files again` rebuilds all Resources with the new content type's model (e.g., one Resource per page for a book), replacing any label, order, or file setting changes.
   - Or click a Resource's pencil to change its `Resource type` by hand.
5. `Save as draft`, or click `Next` to `Deposit` and click `Deposit` (see [Add, replace, or remove files](manage-files.md)).

## Many items

1. In the `Bulk actions` menu, under `Manage structural metadata`, choose `Update content type` (see [Run a bulk action](bulk-actions.md) for choosing objects and reading the log).
2. Check what to change:
   - `Change content type`, then choose the `New content type`.
   - `Change viewing direction (books and images only)`, then choose the viewing direction.
   - `Change resource types`, then choose the `Current resource type` and the `New resource type`. Every Resource of the current type is changed. The form suggests mappings (e.g., Book → page, Image → image).
3. Choose the items, leave `Deposit objects once action is complete` checked to deposit them (or uncheck it to leave Drafts), and click `Submit`.

## Notes

- The bulk action doesn't rebuild Resources; only the resource types you map are changed. Check the results on an item's `Structure` tab.
- Only file and geo items can have files in folders (hierarchical filepaths), so changing such an item to another content type fails validation until the files are moved out of folders. See [Deposit files in folders](hierarchical-filepaths.md).
- Changing an item away from web archive binary makes each file's shelve setting match its publish setting.
