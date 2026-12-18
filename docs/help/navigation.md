---
title: Finding your way around
summary: The layout of Argo B3 — the header menus, the search bar, the dashboard, and the pages for objects — and where each kind of task starts.
section: Getting started
position: 1
---

## Header

The header is at the top of every page.

- `Notifications`: your recent Notifications and your `Email settings`.
- `Feedback`: email SDR support.
- `Workflow status`: workflow process counts for objects (the workflow status view of a search; see [Search and filter objects](search-and-filter.md)).
- `Bulk actions`: a menu with `Recent bulk actions` (your bulk action history), the `Bulk actions menu` page, and every bulk action you can run, grouped into sections: `Perform actions`, `Register and deposit`, `Tags and reporting`, `Modify objects`, `Manage structural metadata`, `Manage rights and administrative metadata`, `Manage descriptive metadata`, and (admins only) `Manage permissions`. See [Run a bulk action and read its log](bulk-actions.md).
- `Register and deposit`: register a single `Item`, `Collection`, `APO`, or `Agreement`; or, for multiple items, `Register multiple items`, `Register multiple items (via CSV)`, or `Deposit multiple items`. Options you lack permission for are disabled.
- `Reports`: the `Druid report` and the `Aggregate report`. See [Run a report](reports.md).
- `Admin` (admins only): `Manage permissions` and `Impersonate`. While impersonating, a `Stop impersonating` link appears.

## Search bar

Below the header on every page: a `Search by keyword` box, a `Search` button, and an `Advanced search` link. See [Find an object](find-an-object.md) and [Search and filter objects](search-and-filter.md).

## Dashboard

The home page (`Argo dashboard`). The left column has:

- `Go to a druid`: open an object by its druid.
- `Register & deposit single object`: buttons to register an `Item`, `Collection`, `APO`, or `Agreement`.
- `Register or deposit multiple items`: `Register multiple items`, `Register multiple items (via CSV)`, and `Deposit multiple items`.
- `Admin` (admins only): `Manage permissions` and `Impersonate`.

The main column has collapsible sections:

- `Recently viewed`: objects you opened recently.
- `Multi-item deposits`: your recent Multi-Item Deposits, with `View all multi-item deposits`.
- `Recent drafts and deposits`: objects you recently changed or deposited, with their status.
- `Pinned searches`, `Pinned items`, `Pinned collections`, `Pinned APOs`, `Pinned tags`, `Pinned virtual objects`: your Pins (see [Pin objects, searches, and tags](pins.md)).

## Object pages

Every item, collection, APO, agreement, and virtual object has a page, reached from search results, `Go to a druid`, or any link to it. A `Read only` badge next to the title means you can view but not change the object.

**Top:** the title, a `Pin` button, and a badge with the object type. An embargoed item shows its embargo release date.

**Left column** (buttons depend on the object type and your permissions):

- `Actions` (does not require new version): `Download description`, `Download structural metadata`, `Download virtual object CSV` (virtual objects), `Republish`, `Manage release` (items and collections), `Manage tags`, `Register & deposit collection` (APOs), and `Copy registration settings for` (items).
- `Update` (creates new version): `Redeposit with Goobi` (image and book items), `Extract text` (items), `Apply APO defaults`, and `Refresh from FOLIO`.
- `Admin` (admins only): `Manage permissions` (APOs and collections) and `Decommission` (items).
- `Discard`: `Discard draft`, or `Purge` for an object never deposited.

**Status box:** the object's state (e.g., `Registered`, `Deposited, in draft`, `Assembling...`, `Depositing...`, `Deposited`, `Error`) and, when changes are possible, these buttons:

- the edit button for the object type: `Edit item`, `Edit collection`, `Edit APO`, or `Edit agreement`
- for objects with files: `Add files and deposit` before the first deposit, or `Edit files and structure` after it
- `Deposit`, when a Draft can be deposited

Next to the status box are `Released to` / `Not released` (items and collections), `Agreement` (APOs), and the object's tags.

**Tabs:** `Details` (with pencil buttons such as `Edit description` and `Edit source ID` beside each section), `Description preview`, `Constituents` (virtual objects), `Files` and `Structure` (objects with files), `Workflows`, `Versions`, `Events`, `Releases` (items and collections), `Cocina JSON`, and `SOLR doc`. Tabs that don't fit appear under a `More` menu.

## Managing files

`Add files and deposit` or `Edit files and structure` opens the manage files flow, with these steps: `Item details`, `Add and edit files`, `Structure files`, and `Deposit` (agreements skip `Item details`). See [Manage files of a deposited item](manage-files.md) and [Deposit files for one item](deposit-files-for-an-item.md).

## Notifications

`Notifications` in the header lists your `Recent` notifications (e.g., a deposit failed, a bulk action finished, a Multi-Item Deposit settled). Notifications also appear briefly as pop-ups while you use the app. Under `Email settings`, choose which notifications are also emailed to you.
