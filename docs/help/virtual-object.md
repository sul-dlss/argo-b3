---
title: Create a virtual object
summary: Group items into a virtual object, which presents their content together, with the Create virtual object bulk action.
section: Organize and administer
position: 4
---

A virtual object is an item whose structure borrows resources from other items (its constituents), in a set order.

## Before you start

- Register the virtual object itself as an item (it can have no files), and deposit it. See [Register an item](register-an-item.md).
- The virtual object must not have an open version: deposit or discard its Draft first.
- You need permission to edit the virtual object.

## Create it

1. Make a CSV or Excel file with no header row. Each row has the virtual object's druid in the first column, followed by its constituents' druids in the order they should appear in the viewer. One file can create several virtual objects, one per row.
2. Open `Bulk actions` and choose `Create virtual object` (under `Manage structural metadata`).
3. Upload the file under `Upload a CSV or Excel file`, enter `Describe this bulk action`, and click `Submit`.
4. Check the bulk action's log for each row's result (see [Run a bulk action](bulk-actions.md)).

A new version of each virtual object is opened and deposited. A virtual object with many constituents may take several minutes.

## See its constituents

- On the virtual object's page, the `Constituents` tab lists the `Items in this virtual object`.
- `Download virtual object CSV` (under `Actions`) downloads its constituents in the same format, to edit and upload again.
- Each constituent's PURL links to the virtual object.

## Notes

- To change the constituents or their order, run `Create virtual object` again with the full new list for that virtual object: it replaces the previous constituents.
