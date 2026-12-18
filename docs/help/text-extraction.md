---
title: Run OCR or speech-to-text
summary: Extract text from an item's files, with OCR for book, image, and document items or captions and transcripts for media items, from the item's page or for many items with a bulk action.
section: Change a deposited item
position: 6
---

Text extraction adds machine-generated text to an item's files: OCR text for book, image, and document/PDF items, or captions and transcripts for media items. Speech-to-text isn't enabled in every environment; where it isn't, media items can't have text extracted.

Text extraction runs as part of a deposit: it creates a new version (or uses the open Draft), and the version is deposited when text extraction finishes.

## For one item

1. Open the item's page.
2. Under `Update`, click `Extract text`. The button is enabled only when you can edit the item, its content type supports text extraction, and its status is `Deposited` or `Deposited, in draft`.
3. On the `Extract text` page, for OCR, choose the languages of the text under `Search for a language`. Choosing many languages may slow OCR and lower its quality.
4. Optionally, change the `Version description` (it defaults to "Extract text") and add `Additional recipients` to notify.
5. Click one:
   - `Extract text and deposit`, to deposit now. Text extraction starts, and its workflow deposits the version when it's done.
   - `Save as draft`, to save the request in the Draft. Text extraction runs when the item is next deposited.

If the item's files have unsaved changes in manage files, `Extract text and deposit` isn't offered: save or deposit them from manage files first.

## While depositing files

You can also ask for text extraction when depositing files:

- In manage files, answer `Run OCR?` (book, image, and document items) or `Do you want to auto-generate captions or transcripts for the media?` (media items). See [Manage files](manage-files.md).
- In a Multi-Item Deposit, the same questions are asked in File Check. See [Deposit many items](multi-item-deposit.md).

## For many items

1. Search for the items, or have a list of druids ready.
2. Open `Bulk actions` in the header and choose `Text extraction` (under `Modify objects`).
3. Choose the items (from your last search or a list of druids) and, for OCR, the languages.
4. Submit the bulk action. Each item gets a text extraction workflow that deposits its version when it's done. See [Run a bulk action](bulk-actions.md) for following its progress.

Items whose content type doesn't support text extraction, that you can't edit, or that are being assembled are reported as failures in the bulk action's log.

## What you get

- OCR: text files for each page or image (e.g., ALTO XML) added to its Resource, and for the whole item a PDF and a plain-text file.
- Speech-to-text: caption (VTT) and transcript files for each media file.

## Notes

- Don't run OCR on images that have no printed or typed text, or speech-to-text on media without speech or lyrics.
- Text extraction won't overwrite text files that were made outside SDR or that were corrected for accessibility.
- Follow the deposit as for any other: see [Check whether a deposit is complete](check-deposit-status.md).
