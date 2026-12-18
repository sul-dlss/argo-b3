---
title: Search and filter objects
summary: Find objects with keyword or advanced search, narrow results with facets, sort them, and see workflow status for a search.
section: Find objects
position: 2
---

## Keyword search

1. Type words in the `Search by keyword` box at the top of any page (e.g., a title, source ID, or druid). Leave it empty to search all objects you can see.
2. Click `Search`. Results appear under `Item, collection, and APO results`.
3. When you searched with words and no filters, matching `Project results`, `Tag results`, and `Ticket results` also appear above the objects; click one to search for objects with that project, tag, or ticket.

## Narrow results with facets

The left column lists facets: e.g., `Project`, `Tag`, `Ticket`, `Object type`, `Content type`, `Collection`, `APO`, `MIME type`, `Access rights`, `Released to SearchWorks`, `Released to EarthWorks`, `Released to search engines`, `Registered date`, `Last deposited date`, `First deposited date`, `Last draft opened date`, `Workflow > Process > Status`, `Language`, `Format`, and `Year`.

1. Open a facet and check a value. The results update.
2. To find objects *without* a value, click `exclude` next to it; it then shows as `excluded`.
3. Some facets with several values checked have an And / Or toggle: And finds objects that have all the checked values, Or finds objects that have any of them.
4. Some facets (e.g., `APO`, `MIME type`) have a search box for finding a value; date facets let you enter a range.

Your choices are listed under `Your selections` above the results. Click the X on a choice to remove it, or `Clear all` to remove all of them.

## Sort

Click the `Sort by` button above the results and choose e.g. `Relevance`, `Last deposited date (descending)`, `Last updated date (descending)`, `Registered date (descending)`, `Source ID`, `Title`, or `Druid`.

## Advanced search

1. Click `Advanced search` next to the search box.
2. Enter a query using uppercase AND, OR, and NOT, quotes for phrases, and parentheses to group terms. Words without an operator are joined with AND.
3. Click `Search`. Facets, sorting, and views work as for a keyword search.

## Workflow status view

Above the results, switch between `Search results view` and `Workflow status view`. The workflow status view shows, for the objects of the search, how many are `Waiting`, `Started`, `Error`, or `Completed` at each process of each workflow. Refine it with the same facets. `Workflow status` in the header opens this view. To retry errors from it, see [Retry a process in error](retry-process-errors.md).

## Act on the results

- `Bulk actions` above the results runs a bulk action on the search's objects. See [Run a bulk action](bulk-actions.md).
- To download a spreadsheet about the objects of a search, use the `Druid report` or `Aggregate report`. See [Run a report](reports.md).
- To save the search, click `Pin` beside `Your selections`. See [Pin objects, searches, and tags](pins.md).

## Notes

- You see only objects you have permission to view.
- Changes take a moment to appear in search results, since the search index updates after each change.
