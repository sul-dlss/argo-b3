---
title: Refresh a description from FOLIO
summary: Replace an item's or collection's description with one made from its FOLIO record, for one object or many.
section: Change a deposited item
position: 7
---

Refreshing replaces the whole description with one made from the FOLIO record, so changes made to the description in Argo B3 are overwritten. Only items and collections can be refreshed, and only when their FOLIO Instance HRID is marked `Refresh on deposit`. Refreshing needs an open version, so it creates a Draft (or changes the open one).

## For one object

1. Open the object's page.
2. Under `Update`, click `Refresh from FOLIO`.
3. Check that the `FOLIO Instance HRID` and `FOLIO title statement` shown are the record you expect.
4. Enter a `Version description` (it starts as "Refresh from FOLIO").
5. For an item, you can choose `Additional recipients` to be notified when the deposit completes or fails.
6. Click `Refresh from FOLIO and deposit`, or, for an item, `Refresh from FOLIO and save as draft` to make more changes before depositing.

`Refresh from FOLIO` is disabled when:

- you can't edit the object;
- the object has no FOLIO Instance HRID marked `Refresh on deposit` (add or mark one in the description: see [Edit the title and description](edit-description.md));
- the object is being staged, assembled, or deposited, or is In Error.

If the FOLIO record can't be retrieved, its title isn't shown and both buttons are disabled; try again later.

## For many objects

1. Choose the objects with a search, or have a list of druids ready.
2. Open `Bulk actions` and choose `Refresh metadata from FOLIO`.
3. Choose `From last search` or `From druid list` (and enter the druids).
4. Enter `Describe this bulk action`, and leave `Deposit objects once action is complete` checked to deposit each object, or uncheck it to leave Drafts.
5. Click `Submit`, then follow the results on the bulk action's page (see [Run a bulk action](bulk-actions.md)).

## Notes

- If an item's files have unsaved changes in manage files, the deposit button is replaced by a message: save or deposit the files from manage files first, or save the refresh as a draft.
