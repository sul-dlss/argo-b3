---
title: Deposit many items from a mount or Globus (Multi-Item Deposit)
summary: Deposit files for many registered items at once, one folder per item, from a mount or a Globus transfer, checked in three steps before anything is deposited.
section: Deposit
position: 2
---

A Multi-Item Deposit takes each item's files from its own folder and deposits them. It has three steps: Discovery (check the manifest and find each folder's files), File Check (configure and check each item's structure), and Deposit Initiation (check that every item can be deposited, then deposit them all). Nothing is deposited until the last step, and only if every item passes.

## Before you start

- Register the items first (see [Register many items](register-multiple-items.md)). A Multi-Item Deposit only deposits existing Items; it doesn't register them.
- You need permission to register items; otherwise `Deposit multiple items` is disabled.
- Put each item's files in its own folder on a mount, or be ready to transfer them with Globus.
- Make a manifest: a CSV file with two columns, "druid" and "folder", one row per item. The folder is the item's folder, relative to the file location you choose (the mount path, or the top of the Globus folder). Each druid and each folder may appear only once.
- For media items, a structural metadata CSV is required (see File Check below).

## Start a Multi-Item Deposit

1. In the header, open `Register and deposit` and click `Deposit multiple items`, or click `Deposit multiple items` on the dashboard under `Register or deposit multiple items`.
2. The `Multi-item deposit` page opens on its first step, `Discover files and check manifest`.

## Step 1: Discover files and check manifest (Discovery)

1. Optionally, fill in `Describe this deposit`, to recognize it later in lists.
2. Under `Upload manifest`, choose:
   - `Upload from a computer`, and choose the manifest file, or
   - `Include with your files below`, if the manifest is a file named manifest.csv at the top of the file location.
3. Under `Select how to upload files`, choose:
   - `Select files from mount`, and pick the `Mount path` (start typing to search for a mount), or
   - `Globus`, then click `Create Globus link`, then `Open Globus`, and transfer the files in Globus. Wait until the transfer is done.
4. Click `Discover files and check manifest`. Argo B3 shows a processing page while it checks; you can leave, and you'll get a Notification when it finishes.
5. Under `Results of checking manifest`, a summary and a table list each item with its folder, number of files, content type, `Deposit type` ("new item" or "redeposit"), and `Status`.
   - If you see `We found errors with the manifest.`, fix the manifest, the folders, or the items, then click `Discover files and check manifest` again.
   - If you see `No errors with manifest`, click `Next`.

Common Discovery errors include an object that doesn't exist or isn't an Item, no permission to update it, a folder not found or empty, files larger than 4 TB, and files with unsaved changes in manage files (save, deposit, or cancel them there first).

## Step 2: Configure deposit and check files (File Check)

1. If any items are book, image, or document/PDF, answer `Run OCR?` under `For book, image, or document/PDF content types`. If you choose `Yes`, pick the languages.
2. If any items are media, answer `Do you want to auto-generate captions or transcripts for the media?` under `For media content types` (not offered in every environment).
3. Answer `Do you want to configure file-specific settings using a structural metadata CSV?`:
   - `Yes, upload a structural metadata CSV`: click `Download structural metadata template CSV` for a template, fill it in, and choose it under `Upload structural metadata CSV`.
   - `Yes, use structural metadata CSV found in file location`: shown when a file named structural_metadata.csv is at the top of the file location.
   - `No`: each item is structured by its content type. Under `Select publish / preserve settings`, choose `Default by file type` or `Publish and preserve all files`. Not offered when any item is media, since media needs a structural metadata CSV.
4. Click `Check files`. As in Discovery, you can leave and get a Notification when it finishes.
5. Under `Results of checking files`:
   - The `Results` tab shows a summary (items, files, total size, MIME types) and each item's status. `Download structural metadata` downloads the structure built for every item.
   - For redeposits, the `File changes` tab lists each file that will be added, deleted, or updated.
   - If you see `We found errors with the files and/or structural metadata CSV.`, fix them and click `Check files` again. If you changed files in the mount or Globus, click `Previous` and run `Discover files and check manifest` again first.
   - If you see `No errors with files or structural metadata CSV`, click `Next`.

## Step 3: Deposit (Deposit Initiation)

1. Enter a `Version description`. For items that are all first versions, it is set for you. Otherwise it applies only to items that don't already have one.
2. Optionally, add `Additional recipients`: other Argo users to notify when the deposit finishes. They can view this Multi-Item Deposit, but get no access to its items, and recipients can't be changed afterwards.
3. Click `Check version status and deposit`.
4. If any item can't be deposited (e.g., a new version can't be opened, or the object changed since Discovery), `Results of checking version status` lists the errors and nothing is deposited. Fix them and try again; if the object changed, go back and rerun Discovery.
5. Otherwise every item's deposit starts, and the Multi-Item Deposit's status page opens.

## Follow the deposit

The status page (`Multi-item deposit`) shows counts (`Total items`, `Items in progress`, `Items with errors`, `Items not deposited`, `Items complete`), the settings used, and each item's status. It refreshes itself. `Download report` downloads a CSV of every item and its status.

You get a Notification when every item is complete or in error. For an item in error, open its page from the druid link and fix it there: see [Check whether a deposit is complete](check-deposit-status.md).

## Find past Multi-Item Deposits

- The dashboard's `Multi-item deposits` section lists your recent ones; click `View all multi-item deposits` for the full list, which you can filter by `Statuses` and `Submitted date`.
- Click a deposit's link (e.g., "Multi-item deposit 12") to open it. A deposit that is not submitted opens on its current step, so you can continue it.
- `Workflow status` opens the workflow status view for its items (see [Retry a process in error](retry-process-errors.md)).

## Deposit new files for items already deposited

Run a new Multi-Item Deposit with the same items. Discovery shows them as "redeposit". The folder replaces the item's files: files added to the folder are added, changed files are updated, and files no longer in the folder are deleted. Check the `File changes` tab in File Check before depositing.

## Notes

- Errors block the next step; warnings don't. Read warnings anyway: for example, a redeposit replaces file changes saved in an item's Draft but not deposited.
- To abandon a Multi-Item Deposit before it is submitted, click `Discard`. Its results are deleted from Argo; files on the mount or in Globus are not.
- An item can't be changed in manage files and in a Multi-Item Deposit at the same time: if the item changes after Discovery, File Check and Deposit Initiation report that it changed, and you need to run Discovery again.
