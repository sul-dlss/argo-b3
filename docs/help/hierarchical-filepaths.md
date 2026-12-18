---
title: Deposit files in folders (hierarchical filepaths)
summary: Keep files organized in folders (e.g., a dataset's directory tree) when depositing; allowed only for the file and geo content types.
section: Deposit
position: 3
---

A file's path can include folders (e.g., "data/2024/results.csv"). These are hierarchical filepaths. Only items with the file or geo content type may have them; SDR rejects them for every other content type.

## Deposit one item with folders

1. Make sure the item's `Content type` is file (or geo). You can set it on the `Item details` step of the manage files flow.
2. On the `Add and edit files` step, add the files with their folders:
   - `Select files from computer`: drag and drop the folders into the box. (`Select files to upload` picks individual files, without folders.)
   - `Globus` or `Select files from mount`: files in subfolders are discovered with their folders.
3. Continue through `Structure files` and `Deposit` as usual. See [Deposit files for one item](deposit-files-for-an-item.md).

With the file content type, each file gets its own Resource.

## Deposit many items with folders

In a [Multi-Item Deposit](multi-item-deposit.md), each item's folder on the mount is searched, including subfolders, and files in subfolders keep their folders. Discovery warns about empty files and empty folders. Use the file or geo content type for these items; for other content types, File Check reports the folders as an error.

## Seeing folders

Under `Files` in the manage files flow and on the item's `Files` tab, folders show as collapsible rows in the `File/folder name` column. Expand a folder to see its files. A folder exists only while it contains a file; it isn't a Resource.

## If the content type doesn't allow folders

- When structuring, the content type's model isn't used, and a message says why ("the files are organized into folders"). Each file gets its own Resource instead.
- The structure shows the error "Hierarchical filepaths are only allowed for the file and geo content types", listing the files, and the item can't be deposited.

To fix it, change the content type to file (see [Change content type](change-content-type.md)), or remove the folders from the files and add them again.
