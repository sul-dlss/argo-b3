# Project Guidelines
Argo-B3 is a Rails application supporting the management of digital objects in the Stanford Digital Repository (SDR).

## Architecture

- Domain behavior usually lives in Cocina-backed Active Model form objects and presenters (built on Voids; see References) rather than conventional Active Record models.
- Structural metadata lives in Active Record `Content*` models (see GLOSSARY "Structural Metadata Terms"); read README "Structural metadata" before planning changes to it. Structural changes reach the cocina object via `CocinaObjectMutators::StructuralMutator` and `Sdr::Repository.update`, as in `StageFilesJob`.
- The database schema is `db/structure.sql` (there is no `schema.rb`); local services (Postgres, Redis, Solr, DSA) are in `compose.yaml`.
- Authorization: `ApplicationPolicy` has `pre_check :allow_admins`, so admins pass every rule; policy rules decide only for non-admins.
- `Current.effective_groups` is read only by the `Authentication` concern and Action Policy classes. Search and Solr services never read it; they receive a `Permissions::UserScope` as an explicit `user_scope:` argument, which controllers and jobs supply (`current_user_scope` in controllers).
- Solr is a derived index that lags DSA. Use it for search and for display values (e.g., titles), but read the state of an object that code acts on (workflow and Process status, version status, milestones) from DSA through the `Sdr::*` services (e.g., `Sdr::WorkflowService`, `Sdr::VersionService`).

## Conventions

- Before writing or reviewing code or specs, read `CODING_STANDARDS.md`: the judgement calls linters don't enforce.
- Before designing, writing, or reviewing UI (views, components, SCSS, UI JavaScript, user-facing copy), read `DESIGN_STANDARDS.md`.
- Before changing models, forms, presenters, or search, or adding a facet, search result field, sort option, or bulk action, read the matching `README.md` section; the "Adding ..." sections are step-by-step recipes.
- Changes and additions to the README should be for high level architectural notes and design choices only and should not include code level implementation details (which can be added inline in the code if warranted).
- When a change alters a label, page flow, entry point, or permission that a page in `docs/help/` describes, or adds a feature staff will use, update or add the help page in the same PR (README "Help guide"). Help pages are public: no druids, workgroup names, people's names, internal hostnames, or ticket links.
- When implementing an issue, its text is the spec, including its comments, with later comments taking precedence over earlier text. The text sets the scope: build only the elements and behavior it names. Screenshots and Figma designs show how those named elements look and where they go: where the text disagrees with the design, follow the text; where the text is silent about a named element's details, follow the design. Leave out anything the design shows that the text doesn't name (e.g., a new button, badge, or page layout), even if it looks intended. List each disagreement you resolved, and each design element you left out, as a provisional decision in the PR description.

## Testing notes

- In a new git worktree, run `bin/setup-worktree` before specs or linters (it copies gitignored local files, installs JS dependencies, and builds CSS). Run its dev server with `PORT=<free port> bin/dev`.
- In a Claude Code cloud session, Postgres runs natively and `bin/cloud-services` starts the other services on first use: a test Solr when specs run (one per `bin/parallel_rspec` process), and Solr, Redis, and DSA when `bin/dev` starts. Don't run `docker compose up`: it also starts the `db` container, which conflicts with the native Postgres. To start a service by hand, run `bin/cloud-services <service>` (e.g., `solr-test1` or `app`).
- Run only the specs relevant to the change (`bin/rspec <files>`); for broad or full runs use `bin/parallel_rspec`. Set `COVERAGE=false` to drop SimpleCov output.

## Integration tests

End-to-end Argo-B3 functionality is covered by `spec/features/accessioning/argo_b3_*_spec.rb` in sul-dlss/infrastructure-integration-test (usually at `../infrastructure-integration-test`). Current specs and the functionality they cover:

- `argo_b3_single_item_deposit_spec.rb`: registering an item, uploading files, structuring files, depositing, verifying technical metadata, searching, and viewing the item and its PURL; then changing the title via the description spreadsheet, deleting and adding files in manage files, and redepositing; then making the item dark (Overwrite File Access) and redepositing, verifying it is removed from PURL.
- `argo_b3_multi_item_deposit_spec.rb`: registering items with different content types (Register items bulk action), a Multi-Item Deposit from a mount with an uploaded manifest, then a second Multi-Item Deposit that adds and deletes files, verifying the items, their PURLs, and preservation.
- `argo_b3_geo_multi_item_deposit_spec.rb` (stage only): registering raster and vector geo items (Register multiple items form), a Multi-Item Deposit from a mount, verifying the GIS workflows (gisAssemblyWF, gisDerivativeWF), file details (sizes, mime types, roles), and the description published to PURL, then releasing to EarthWorks (Manage release form).
- `argo_b3_virtual_object_creation_spec.rb`: registering image items (Register items bulk action) and a Multi-Item Deposit of them from a mount, registering an item without files (Register an item form, "Register only") and depositing it, then making it a virtual object of the deposited items (Create virtual object bulk action), verifying its constituents on the object page (Items in this virtual object) and that each constituent's PURL links to it.
- `argo_b3_web_archive_seed_deposit_spec.rb`: registering a web archive seed item without files and depositing it, verifying wasSeedPreassemblyWF, the generated thumbnail, and the archived URL published to PURL; then replacing the thumbnail in manage files and redepositing, verifying the thumbnail and description generators are skipped.

Remind the developer to run an integration spec before merging, naming the spec, when a change could break it in ways argo-b3's specs can't catch:

- calls to other SDR services in the spec's flow: repository saves and version open / close (`Sdr::Repository`, `Sdr::VersionService`), staging files (`StageFilesJob`, `CocinaObjectMutators::StructuralMutator`), or starting accessioning.
- a label, heading, id, or page flow that the spec drives (search the spec file for it).

If you notice an `argo_b3_*_spec.rb` not listed above, ask the user to update this list.

## Checks

- Before reporting work done, run `bin/rake lint` (rubocop, erb_lint, herb, JS and SCSS linters, i18n-tasks); fix offenses before committing. While iterating, `bin/rake lint:changed` lints only changed files. Both end with a summary of the offenses and `LINT OK` or `LINT FAILED: <linters>`, so `tail` the output rather than rerunning linters.

## Agent skills

Configuration for the mattpocock-skills plugin, kept here rather than in `docs/agents/` (rerunning `/setup-matt-pocock-skills` would recreate that directory).

- **Issue tracker**: GitHub issues in sul-dlss/argo-b3. PRs are not a request surface for triage.
- **Domain docs**: `GLOSSARY.md` (single context, no ADRs).
- **Triage labels**: these labels also start cloud agent sessions (README "Agent workflow"). Don't add `bug` or `enhancement` labels.

| Triage role | Label |
| --- | --- |
| `needs-triage` | `ok claude : triage` |
| `ready-for-agent` | `ok claude : implement` |
| `needs-info`, `ready-for-human` | `ok claude : human please` |
| `wontfix` | `ok claude : human please` (recommend; don't close) |

## References
For gems, read the source at the indicated path rather than guessing interfaces. If this local source isn't available, read from GitHub.

- Voids (Repository: https://github.com/sul-dlss/voids) - Active Record-like base for the form objects and models. It can usually be found locally for reading at `../voids`.
- Cocina Models (Repository: https://github.com/sul-dlss/cocina-models, Namespace: `Cocina::Models`) - Ruby implementation of the SDR data model for DROs (digital repository objects), Collections, and Admin Policies. It can usually be found locally for reading at `../cocina-models`.
- DOR Services Client (Repository: https://github.com/sul-dlss/dor-services-client, Namespace: `Dor::Services::Client`) - Client for interacting with DOR Services App (DSA), the backend of SDR. It can usually be found locally for reading at `../dor-services-client`.
- DOR Services App (DSA) (Repository: https://github.com/sul-dlss/dor-services-app) - The SDR backend: object persistence, versioning, and workflow definitions (`config/workflows/*WF.xml`, e.g., `goobiWF.xml`). It can usually be found locally at `../dor-services-app`.
- Robots that run workflow steps: `../common-accessioning` (accession, assembly, OCR, speech-to-text) and `../gis-robot-suite` (GIS assembly and derivatives), with robots under `lib/robots/dor_repo/`.
- Preservation Client (Repository: https://github.com/sul-dlss/preservation-client, Namespace: `Preservation::Client`) - Client for preserved files and versions. It can usually be found locally at `../preservation-client`.
- Pre-Assembly (Repository: https://github.com/sul-dlss/pre-assembly) - Stages and accessions batches of objects from files on a mount. It can usually be found locally at `../pre-assembly`.
- H3 (Hungry Hungry Hippo; Repository: https://github.com/sul-dlss/hungry-hungry-hippo) - The self-deposit app, replacing H2 (happy-heron). "H3" always means hungry-hungry-hippo. It can usually be found locally at `../hungry-hungry-hippo`.
- Argo-B3's deployed settings are not in shared_configs: non-secret settings are `SETTINGS__*` vars in `config/deploy.yml` and `config/deploy.<env>.yml`, and secrets come from Vault (see README "Deployment with Kamal"). Other apps' deployed settings are in `../shared_configs`, one branch per app and environment (e.g., `origin/sul-preassembly-prod`, `origin/dor-services-app-prod`); read them with `git -C ../shared_configs show origin/<branch>:<path>`.
- Technical Metadata Service (Repository: https://github.com/sul-dlss/technical-metadata-service) - Provides technical metadata (e.g., mimetype, dimensions) for deposited files. The API, including response schemas, is in `openapi.yml`; it can usually be found locally at `../technical-metadata-service`.
- SDR View Components (Repository: https://github.com/sul-dlss/sdr_view_components, Namespace: `SdrViewComponents`) - A rails gem to provide reusable view components for SDR applications. It can usually be found locally for reading at `../sdr_view_components`. When working with the UI, prefer reusing components from SDR View Components.
