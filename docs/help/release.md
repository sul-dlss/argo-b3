---
title: Release to SearchWorks or EarthWorks
summary: Choose whether items and collections are released to SearchWorks, EarthWorks, and search engines, and see what has been released.
section: Organize and administer
position: 3
---

Releasing doesn't need a new version. You need permission to edit the object, and dark objects can't be released. Release instructions are only ever added, never deleted: the latest one for each target applies.

## Release an item

1. Open the item's page.
2. Click `Manage release` (under `Actions`, or the pencil in the `Released to` box).
3. For each of `SearchWorks`, `EarthWorks (requires geo coordinates or release will not be successful)`, and `Search engines`, choose:
   - `Follow collection settings`: the item follows its collection's release for that target. This has no effect until the item is in a collection, and it can't be chosen again once the item has its own release for that target.
   - `Release`: release the item, whatever its collection says.
   - `Do not release`: withhold the item, whatever its collection says.
4. Click `Save`.

## Release a collection

1. Open the collection's page and click `Manage release`.
2. Check each target to release to, and choose what to include:
   - `Collection`: releases only the collection, and stops releasing its member items.
   - `Collection and member items`: also releases the member items.
   Leaving a target unchecked releases neither. Member items with their own release for a target are not affected.
3. Click `Save`.

## Release many objects (Manage release)

1. Choose the objects with a search, or have a list of druids ready.
2. Open `Bulk actions` and choose `Manage release` (under `Perform actions`).
3. Choose `Release this object` or `Do not release this object`, and the target.
4. Choose `From last search` or `From druid list`, enter `Describe this bulk action`, and click `Submit`.

For items, this overrides their collections' release; for a collection, it releases only the collection itself, not its members.

## See what has been released

- On an object's page, the `Released to` box (or `Not released`) links to where it is released.
- The `Releases` tab lists every release instruction, with who made it and when.
- In search results, filter with `Released to SearchWorks`, `Released to EarthWorks`, or `Released to search engines` (`Currently released` or `Not released`, and a date range).
- The `Released to` field of the `Druid report` lists releases for many objects (see [Run a report or export](reports.md)).

## Notes

- To send an object's published state to PURL and its release targets again without changing it, click `Republish` (under `Actions`) on its page, or run the `Republish` bulk action for many objects.
