---
title: Register many items
summary: Register a batch of items that share settings with the Register items form, or items with their own settings from a spreadsheet, and download the registration report and tracking sheets.
section: Register
position: 2
---

There are two ways to register many items:

- The `Register items` form, when the items share a content type, APO, collections, rights, and tags, and differ only in source ID, title, barcode, and FOLIO Instance HRID.
- The `Register items` bulk action, when each item needs its own settings (e.g., a different APO or content type), given in a spreadsheet.

You need permission to register items, with edit permission on the APO and collections you choose.

## Items that share settings (the form)

1. Open the `Register and deposit` menu in the header and choose `Register multiple items`, or click it on the dashboard under `Register or deposit multiple items`.
2. Choose the `Content type` (and, for book and image, the `Viewing direction`).
3. Choose the `APO`. Its default access, use and reproduction, copyright, and license fill in; change them if needed. Choose any `Collections`.
4. For image and book items, choose whether to `Deposit with Goobi`.
5. Add any tags.
6. Under `How do you want to enter items?`, choose one:
   - `Upload CSV from computer`: a CSV with a source_id column (required) and optional title, barcode, and folio_instance_hrid columns, one row per item.
   - `Enter a tab-delimited list of Barcode, FOLIO Instance HRID, Source ID, and Title`: paste one item per line, columns in that order.
   - `Enter each item individually. Either FOLIO Instance HRID or Title is required.`: fill in a row per item; click `Add another item` for more.
7. Click `Register items`.

The page shows `Validating...` while the items are checked. If any item has errors, the form comes back showing the items with errors (the others are kept): fix or delete them and click `Register items` again, or click `Clear all items and enter again`.

When the items are valid, registration runs as a bulk action and its page opens. See "After registering" below.

## Items with their own settings (spreadsheet)

1. Open the `Register and deposit` menu and choose `Register multiple items (via CSV)`. (It is also `Register items` in the `Bulk actions` menu.)
2. Under `Upload a CSV or Excel file`, choose your spreadsheet. The page lists the columns: administrative_policy_object, collection (optional), initial_workflow, content_type, reading_order (for book and image), source_id, folio_instance_hrid (optional), barcode (optional), title (unless a folio_instance_hrid is given), rights_view, rights_download, rights_location (for location-based access), rights_controlledDigitalLending (optional), project_name (optional), tags and tickets (optional, may repeat).
3. Optionally fill in `Describe this bulk action`.
4. Click `Submit`.

## After registering

The bulk action's page shows its progress, with `Total / Success / Failed` counts. When it finishes:

- Under `Downloads`, download the `Registration report` (a CSV of the registered items and their druids) and `Tracking sheets` (a printable PDF for the items).
- The `Registration report` tab lists the registered items; the `Errors` tab lists items that failed.
- After using the form, `Register more items` opens the form again with the same settings, and `Deposit multiple items` starts a [Multi-Item Deposit](multi-item-deposit.md), where you can deposit files for them.

You can find the bulk action later under `Recent bulk actions` in the `Bulk actions` menu. See [Run a bulk action and read its log](bulk-actions.md).

## Notes

- To start from an existing item's settings, open its page and choose `Copy registration settings for` > `Multiple items`.
- Registered items have an open first version (a Draft) until they are deposited.
