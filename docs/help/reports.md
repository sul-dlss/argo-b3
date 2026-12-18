---
title: Run a report or export
summary: Download a spreadsheet of fields for chosen objects (Druid report), count objects by APO, collection, status, and more (Aggregate report), or export metadata with bulk actions.
section: Reports
position: 1
---

Reports cover only the objects you can view. Choose the objects with a search first if you want to report on them ("From last search").

## Druid report: a spreadsheet of fields, one row per object

1. From the header, open `Reports` and choose `Druid report`.
2. Under `Select source of items for report`, choose `From last search` or `From druid list` (and enter the druids).
3. Under `Select fields to include in report`, check the fields you want, grouped as `Frequently used`, `Description`, `History`, `Identifiers`, and `Content`. `Select all` and `Deselect all` help.
4. Check the `Preview`, which shows the first rows and updates as you change the source or fields.
5. Click `Download`. A CSV file (report.csv) downloads, opening in a new tab.

Fields include, for example, druid, PURL, title, source ID, collection, tags and projects, status, `Released to`, content type, APO, access rights, dates (registered, deposited, published, embargo release), version, Processes in error, FOLIO Instance HRID, barcodes, DOI, and file, resource, and constituent counts and preservation size.

## Aggregate report: counts by category

1. From the header, open `Reports` and choose `Aggregate report`.
2. Under `Select source of items for report`, choose `From last search` or `All objects`.
3. Under `Select sections to include in report`, check the sections you want (e.g., `Totals`, `APO`, `Collection`, `Status`, `Content type`, `Object type`, `MIME type`, `License`, `Release`).
4. Click `Generate report`. The counts appear below the form.

## Other exports

Each of these runs as a bulk action on chosen objects (`From last search` or `From druid list`), and its file is downloaded from the `Downloads` box on the bulk action's page when it finishes (see [Run a bulk action](bulk-actions.md)):

- `Download descriptive metadata spreadsheet`: the description spreadsheet, to edit and upload (see [Edit the title and description](edit-description.md)).
- `Download descriptive metadata as MODS XML`.
- `Export structural metadata`: a spreadsheet of each object's structure.
- `Export tags`: each object's tags, including Project and Ticket tags.
- `Export FOLIO instance HRIDs, barcodes and serials metadata`.
- `Download checksum report`: checksums and sizes of each file.
- `Download tracking sheets`: PDF tracking sheets for digitization.
- `Download full Cocina JSON`.

For one object, its page also offers `Download description` and `Download structural metadata` under `Actions`.
