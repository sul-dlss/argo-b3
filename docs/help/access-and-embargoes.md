---
title: Change access and set embargoes
summary: Change an item's Object Access, set or change an embargo, and update its license, copyright, and use and reproduction statements, for one item or with bulk actions for many.
section: Change a deposited item
position: 4
---

You need permission to edit the item. Changes open a new version (a Draft) and are public once deposited.

## One item

1. On the item's page, click the `Edit APO, collections, rights` pencil beside `APO, collection, rights`, or click `Edit item` and open the `APO, collection, rights` tab.
2. Under `Access settings`, choose:
   - `Without embargo`: set `View access`, `Download access`, and, for location-based access, `Location`.
   - `With embargo`: enter `When will this embargo end?` (YYYY-MM-DD), then the `Access settings during embargo` and the `Access settings once embargo ends`.
3. Leave `Overwrite file-level rights` checked to give every file the new access when it changes, or uncheck it to keep each file's own access. See [Hide files or set access for individual files](hide-files-and-file-access.md).
4. Change `Use and reproduction`, `Copyright`, or `License` if needed.
5. `Save as draft`, or go to the `Deposit` tab, enter a `Version description`, and click `Deposit`.

`Apply APO defaults` beside the `APO` field fills these fields with the APO's defaults; nothing changes until you save. To overwrite an item's access and rights statements with its APO's defaults directly, click `Apply APO defaults` in the `Update` list on the item's page.

Access can also be set in `Access settings` on the `Item details` step of `Edit files and structure`.

## Many items

In the `Bulk actions` menu, under `Manage rights and administrative metadata` (see [Run a bulk action](bulk-actions.md) for choosing objects and reading the log):

- `Update rights`: choose `View access`, `Download access`, and `Location`, then the objects. For collections, only dark or world view access is set.
- `Manage embargo`: upload a spreadsheet (`Upload a CSV or Excel file`) with columns druid, release_date (YYYY-MM-DD), view, download, and optionally location.
- `Update license and rights statements`: for each of `Use and reproduction statement`, `Copyright statement`, and `License`, choose to leave it, remove it, or update it to a new value.
- `Apply APO defaults`: overwrite access settings and rights statements with each object's APO defaults.

Leave `Deposit objects once action is complete` checked to deposit each changed object, or uncheck it to leave them as Drafts.

## Notes

- Bulk `Update rights` changes file access only when it makes an object dark, which always makes the files dark.
- Making an item dark removes it from PURL when deposited, unpublishes its files, and permanently withdraws its earlier public versions. Dark objects can't be released.
- An embargoed item shows its embargo release date on its page. When the embargo is released, the item and every file get the access chosen for once the embargo ends.
