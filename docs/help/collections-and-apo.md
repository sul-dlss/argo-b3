---
title: Change collections or the governing APO
summary: Add an item to or remove it from collections, move objects to another governing APO, and apply an APO's default access and rights.
section: Organize and administer
position: 2
---

These changes create a new version. You need permission to edit the object; to add an item to a collection or move it to an APO, you also need permission for that collection or APO.

## For one item

1. Open the item's page and go to the `Details` tab.
2. Click the pencil `Edit APO, collections, rights`. The edit item form opens on its `APO, collection, rights` tab.
3. Change the `APO` or the `Collections`. `Only view collections in selected APO` limits the collections offered.
4. Click `Save as draft`, or go to the `Deposit` tab, enter a `Version description`, and click `Deposit`.

Changing the APO doesn't change the item's access or rights. To use the new APO's defaults, click `Apply APO defaults` next to the `APO` field before saving.

For a collection, the pencil is `Edit APO and rights`, on the collection's `Details` tab.

## For many objects

1. Choose the objects with a search, or have a list of druids ready.
2. Open `Bulk actions` and choose:
   - `Update collections` (under `Manage structural metadata`): choose the `Collections`. Each item's collections are replaced by the ones chosen. Collections and APOs are skipped.
   - `Update governing APO` (under `Manage rights and administrative metadata`): choose the `New governing APO`. APOs are skipped.
3. Choose `From last search` or `From druid list`.
4. Enter `Describe this bulk action`, leave `Deposit objects once action is complete` checked to deposit each object (or uncheck it to leave Drafts), and click `Submit`.

## Apply APO defaults

This overwrites an item's or collection's access settings and rights statements with its governing APO's defaults.

- **One object:** on its page, under `Update`, click `Apply APO defaults`, enter a version description, and click `Apply APO defaults and deposit` or `Apply APO defaults and save as draft`. The button is disabled while the object is being staged, assembled, or deposited, or is In Error.
- **Many objects:** run the `Apply APO defaults` bulk action (under `Manage rights and administrative metadata`).

## Notes

- From an item's `Details` tab, `All objects with this APO` and `All objects with this collection` search for the other members.
