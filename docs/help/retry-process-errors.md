---
title: Retry a process in error
summary: Retry a workflow process that stopped with an error, for one object from its page or for many objects at once from the workflow status view.
section: Organize and administer
position: 5
---

A process is one step of a workflow (e.g., the shelve step of accessioning). When one fails, the object's deposit stops in error until the process is retried. Retrying sets the process back to waiting so it runs again.

## Retry for one object

1. Open the object's page. Its status box shows `Error` and lists each process in error with its message.
2. Open the `Workflows` tab. A workflow with a process in error is marked `Error`.
3. In that workflow's table for the current version, find the process whose `Status` is `Error`. Its error message is in the `Note` column.
4. Fix the cause if the message points to one (e.g., a problem with a file).
5. Click `Retry` in the process's `Actions` column. A `Retrying process.` message confirms it.

`Retry` requires permission to edit the object; without it the button is disabled.

### Skip or complete a process (admins only)

Admins also see `Skip` and `Complete` beside `Retry`. Use them only when you know the process doesn't need to run again: skipping or completing marks it done without running it, and the workflow continues to its next process.

## Retry for many objects

1. In the header, click `Workflow status`. Or, from search results, choose `Workflow status view` to see the workflow status of the objects in your current search.
2. Narrow the objects with the search box and facets, as in search results (see [Search and filter objects](search-and-filter.md)).
3. Each workflow has a table of its processes, with counts of objects `Waiting`, `Started`, in `Error`, and `Completed`. Click a count to see those objects in search results.
4. Next to an `Error` count, click `Retry` to retry that process for every object in the current search that has it in error. A message confirms that the errors are being retried; it may take a few moments.

From a Multi-Item Deposit, the `Workflow status` link in the list of Multi-Item Deposits opens this view limited to that deposit's items.

## Notes

- If a process fails again after retrying, read its error message, or contact SDR support.
- While assembly is stopped with an error, you can still edit and save the item's Draft, but not deposit it. Once the process is retried, the deposit continues on its own.
- Retrying a process for an item in a Multi-Item Deposit updates that Multi-Item Deposit's status too.
