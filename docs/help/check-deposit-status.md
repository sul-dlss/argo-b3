---
title: Check whether a deposit is complete
summary: See where a deposit is (staging, assembling, depositing, or deposited), find deposits that stopped with an error, and what to do about them.
section: Deposit
position: 4
---

## Check one object

1. Open the object's page (see [Find an object](find-an-object.md)).
2. Look at the status box near the top of the page. Its heading is the object's status:

| Status shown | What it means |
| --- | --- |
| `Registered` | A first version that has never been deposited. |
| `Deposited, in draft` | Deposited before, with a Draft (an open version) not yet deposited. |
| `Initiating deposit...` | A Multi-Item Deposit is starting this item's deposit. |
| `Staging files` | Argo B3 is saving the files to the object before depositing. |
| `Assembling...` | Assembly is running (e.g., creating derivatives such as JP2s, or OCR). |
| `Depositing...` | The version is closed and accessioning is running. Actions are unavailable until it's done. |
| `Deposited` | Complete: the latest version is deposited. |
| `Staging failed` | The files couldn't be staged. |
| `Error` | A process in one of the object's workflows is in error. The box lists each process and its error message. |
| `Deposit stopped` | A Multi-Item Deposit couldn't start this item's deposit, or its Draft was discarded or the object purged before it finished. |

For the detail of each workflow and process, open the `Workflows` tab on the object's page.

## Check your recent deposits

- On the dashboard, `Recent drafts and deposits` lists objects you recently changed or deposited, with their `Status`. Click `View complete list of your recent drafts and deposits` for more.
- For a Multi-Item Deposit, open it from the dashboard's `Multi-item deposits` section: its page counts items in progress, with errors, not deposited, and complete (see [Deposit many items](multi-item-deposit.md)).

## Notifications

Argo B3 tells you when a deposit you started finishes or fails: a message appears while you're using Argo B3, and it is listed under `Notifications` in the header. You get one, for example, when a deposit from manage files fails, when a Multi-Item Deposit's file check finishes, and when a Multi-Item Deposit is complete, with or without errors.

On the `Notifications` page, the `Email settings` tab lets you choose which notifications are also emailed to you.

If you were added as an `Additional recipients` user on someone else's deposit, you're notified too.

## If a deposit is in error

- `Error`: open the `Workflows` tab, find the process in error, fix the cause if needed, and click `Retry`. See [Retry a process in error](retry-process-errors.md). If assembly stopped with an error, you can still edit and save the Draft, but you can't deposit it until the process is retried; depositing then resumes on its own.
- `Staging failed`: click the manage files button in the status box (`Add files and deposit` before the first deposit, `Edit files and structure` after), then save or deposit again. If it fails again, contact SDR support.
- `Deposit stopped`: open the item's page and deposit it from there (for example, from manage files). The Multi-Item Deposit keeps showing the item as in error.

## Notes

- Retrying or fixing an error requires permission to edit the object.
- A deposit can take from minutes to several hours, depending on the number and size of files and whether OCR or other assembly runs.
