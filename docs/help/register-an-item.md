---
title: Register an item
summary: Create a new item (get a druid) with its source ID, content type, description, APO, collections, and rights, then add files now or later.
section: Register
position: 1
---

## Start the form

1. Open the `Register and deposit` menu in the header and choose `Item`, or on the dashboard click `Item` under `Register & deposit single object`.
2. The `Register an item` form opens. Its tabs are `Item details`, `Description`, `APO, collection, rights`, `Tags`, `Release`, and `Register`. Required tabs are marked; use `Next` and `Previous` to move between them.

`Item` is disabled if you don't have permission to register items.

## Fill in the tabs

1. `Item details`:
   - `Source ID`: choose `Enter source ID` and type it, or choose `Enter prefix to autogenerate source ID` and type a prefix. Source IDs must be unique.
   - `Content type` (e.g., book, image, file, media).
2. `Description`, under `How would you like to enter description?`:
   - `Enter title myself`: type the `Title`.
   - `Retrieve description from FOLIO`: enter the `FOLIO Instance HRID`. Use `Preview FOLIO record` to check it, and check `Refresh on deposit` to keep the description in step with FOLIO.
   - `Upload description spreadsheet`: upload a CSV with one row of description.
3. `APO, collection, rights`:
   - `APO`: choose the governing APO. Choosing an APO fills in the access, use and reproduction, copyright, and license fields with that APO's defaults. You can then change them.
   - `Collections`: start typing a collection name or druid. Check `Only view collections in selected APO` to limit the choices.
   - Access (view, download, location, embargo), use and reproduction statement, copyright, and license.
4. `Tags` (optional): add a `Project name`, a `Ticket`, other tags (each a `Tag`), or paste several under `Enter multiple tags`. A tag has two or more terms separated by " : ".
5. `Release` (optional): choose whether to release the item to SearchWorks, EarthWorks, and search engines (see [Release to SearchWorks or EarthWorks](release.md)).

You can only choose an APO and collections that you have permission to edit.

## Register

On the `Register` tab, choose one:

- `Register and add files`: registers the item and opens the manage files flow, where you add files and deposit. See [Deposit files for one item](deposit-files-for-an-item.md).
- `Register only`: registers the item and opens its page. Come back later to add files and deposit.

## Copy the settings of an existing item

To register items like one that already exists:

1. Open the existing item's page.
2. Click `Copy registration settings for` and choose `Single item` (opens `Register an item`) or `Multiple items` (opens `Register items`).
3. The form opens with that item's APO, collections, rights, and other settings filled in. Change what you need and register.

The button is disabled if you can't register items with that item's APO and collections.

## Notes

- A registered item has its first version open as a Draft until it is deposited. A first version can't be discarded, but it can be purged.
- To register many items at once, see [Register many items](register-multiple-items.md).
