---
title: Add, change, or remove tags
summary: Manage an object's tags (including Project and Ticket tags) on its page or for many objects with a spreadsheet, and find objects by tag.
section: Organize and administer
position: 1
---

A tag is two or more terms separated by " : " (e.g., Project : Maps : 2024). Tags are not public. Project and Ticket tags are tags whose first term is Project or Ticket. Changing tags doesn't need a new version. You need permission to edit the object.

## For one object

1. Open the object's page.
2. Click `Manage tags` (under `Actions`, or the pencil in the `Tags` box).
3. Either:
   - type several tags in `Enter multiple tags`, separated by tabs or new lines (Project and Ticket tags can go here too); or
   - under `Or enter tags individually`, edit, remove, or add tags in the tag, project, and ticket lists. Use `Add another tag`, `Add another project`, or `Add another ticket` for more rows. For project and ticket rows, enter only the name or ticket, without the Project or Ticket term.
4. Click `Save`.

## For many objects (Import tags)

Import tags replaces each listed object's tags; it doesn't add to them.

1. Make a CSV or Excel file with no header row. Each row has the druid in the first column, followed by one tag per column for that object (e.g., Project : Example). A row with only a druid removes all of that object's tags.
2. Open `Bulk actions` and choose `Import tags` (under `Tags and reporting`).
3. Upload the file under `Upload a CSV or Excel file`, enter `Describe this bulk action`, and click `Submit`.

To get the current tags as a starting point, run the `Export tags` bulk action on the same objects first and edit its spreadsheet.

## Find objects by tag

- On an object's page, click a tag in the `Tags` box to search for every object with it.
- In search results, filter with the Tags, Projects, and Tickets facets (see [Search and filter objects](search-and-filter.md)).
- Pin a tag to keep it on your dashboard (see [Pin objects, searches, and tags](pins.md)).
