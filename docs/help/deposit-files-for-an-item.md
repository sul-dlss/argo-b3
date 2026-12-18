---
title: Deposit files for one item
summary: Add files to a registered item, structure them into Resources, set item details, and deposit, using the manage files flow.
section: Deposit
position: 1
---

The manage files flow has four steps: `Item details`, `Add and edit files`, `Structure files`, and `Deposit`. Its heading is `Add files and deposit` for an item that has never been deposited, and `Edit files and structure` after that.

You need permission to edit the item, and the item must be editable (e.g., not being accessioned).

## Open the manage files flow

- Right after registering: click `Register and add files` on the `Register` tab of `Register an item`. The flow opens on `Item details`.
- From the item's page: open the `Files` or `Structure` tab and click `Add files and deposit` (or `Edit files and structure`). The flow opens on `Add and edit files`.

## Step 1: Item details

1. Check the `Content type` (and `Viewing direction` for books and images).
2. For content types that support it, choose whether to run OCR (`Run OCR?`) or, for media, `Do you want to auto-generate captions or transcripts for the media?`.
3. Check the `Access settings`. When you change access, check `Overwrite file-level rights` to apply it to every file.
4. Click `Next`.

## Step 2: Add and edit files

Under `Select how to upload files`, choose one:

- `Select files from computer`: drag and drop files (or folders) into the box, or click `Select files to upload`. Up to 10GB or 25,000 files per upload.
- `Globus`: click `Create Globus link`, then `Open Globus` and transfer your files. When the transfer is done, click `Discover files`.
- `Select files from mount`: start typing the `Mount path`, choose the folder, and click `Discover files`.

The files appear under `Files`, where you can delete any you added by mistake. If the item already has Resources and you add files, choose under `New files have been added. How should they be structured?`: `Append files to structure` (adds only the new files) or `Rebuild structure` (replaces all Resources, losing label, order, and file setting changes).

Click `Next` when done. `Next` is disabled until there is at least one file. Leaving this step structures the files.

## Step 3: Structure files

The files are built into Resources with the model for the content type (e.g., Book makes a Resource per page). A message says which model was used, or why the content type's model couldn't be used (e.g., the files are in folders), in which case each file gets its own Resource.

Here you can:

- Edit, reorder, and delete Resources and their files, and change file settings (see [Manage files](manage-files.md)).
- Click `Update labels if you reordered resources` to renumber labels like "Page 3" in the new order.
- Click `Clear and structure files again` to start the structure over.
- Under `Use a spreadsheet`, download and upload a `Structural metadata CSV` (replaces all Resources and files) or a `Labels CSV` (changes only labels).
- Click `Delete all files and resources` to start over.

Errors in the structure must be fixed before you can deposit. Click `Next`.

## Step 4: Deposit

1. For a later version (not the first), enter a `Version description`, and answer `Do you want to keep the previous version accessible as a public version?`.
2. Optionally choose `Additional recipients`: other Argo users to notify when this deposit completes or fails. Being notified doesn't give them access to the item.
3. Click `Deposit`.

You return to the item's page, where you can follow the deposit's progress. See [Check whether a deposit is complete](check-deposit-status.md).

## Save and come back later

On every step, `Save as draft` saves your changes to the item without depositing, so you can come back later. `Cancel` discards unsaved changes to the files. While files have unsaved changes, the item can't be deposited from elsewhere (e.g., the edit item form or its status box); save or deposit them from the manage files flow.

## Notes

- Files in folders are allowed only for the file and geo content types. See [Deposit files in folders](hierarchical-filepaths.md).
- To deposit many items from a mount at once, use a [Multi-Item Deposit](multi-item-deposit.md).
