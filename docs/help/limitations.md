---
title: What Argo B3 doesn't do
summary: Things staff sometimes look for in Argo B3 that it doesn't offer, and where to go instead.
section: Getting started
position: 2
---

- **Self-deposit.** Depositors outside SDR staff use H3 (the self-deposit app), not Argo B3.
- **Managing workgroup membership.** Workgroups (e.g., a department's staff group) are managed outside Argo B3. Argo B3 grants permissions to workgroups only, never to individual users; admins can change which workgroups have which permissions with `Manage permissions`.
- **Notes on objects.** There's no place for internal notes on an object. Tags are administrative labels that aren't public; see [Add or change tags](tags.md).
- **"Available by request" access, or links to data use agreements.** Access is set with the standard options (see [Change access and set embargoes](access-and-embargoes.md)). An Agreement object belongs to an APO, not to individual items.
- **Deleting a deposited object.** Only an object never deposited can be purged. A deposited item can be decommissioned by an admin, which makes it dark and removes its files but keeps the object.
- **Discarding a first version.** A Draft of an object's first version can't be discarded; purge the object instead.
- **Removing release tags.** Release Tags are only ever added. To stop releasing an object, add a tag that withholds it (see [Release to SearchWorks or EarthWorks](release.md)).
- **Collections inside collections.** A collection can't be a member of another collection.
- **Folders for most content types.** Only the file and geo content types can have hierarchical filepaths (files in folders); see [Deposit an item with files in folders](hierarchical-filepaths.md).
- **Tracking a Goobi redeposit.** `Redeposit with Goobi` sends an item to Goobi, which deposits it later; Argo B3 doesn't notify you of the outcome.
