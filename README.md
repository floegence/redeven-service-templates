# Redeven Service Templates

The public Redeven Service Template standard, historical readers, GitHub source
acquisition SDKs, and official catalog live in this repository. External GitHub
repositories use the same data contract as official templates. Redeven owns
permissions, installation, service execution, and database migrations.

## Author a template

Place `redeven-service-template.json` in the repository root or in a directory
under `templates/`. A directory is one template, including its local assets and
helper scripts. Start with `examples/minimal-host/`.

```json
{
  "kind": "redeven.service-template",
  "schema_version": 4,
  "template_id": "example-web",
  "service_family_id": "example-web",
  "revision": 1,
  "default_locale": "en-US",
  "locales": ["en-US"],
  "spec": {
    "schema_version": 7,
    "kind": "host",
    "endpoint": {"scheme": "http"},
    "host": {"start_script": "exec example-server --port \"$REDEVEN_SERVICE_PORT\""}
  }
}
```

Each declared locale needs a complete `locales/<locale>.json` containing `name`,
`description`, and every declared notice. Unmatched languages use the template's
own `default_locale`. The official catalog additionally requires all ten product
locales. Icons are local, reviewed SVG files. Scripts can reference helper files
through `REDEVEN_TEMPLATE_DIR`; acquisition and validation never execute them.
The service workspace, launch directory, parameters, ports, process ownership,
and permission boundaries remain host-owned.

`kind` is fixed. `schema_version` identifies the source document format;
`spec.schema_version` independently identifies execution data; `revision` is the
author's template revision. An application release and a Git commit are separate
identities. Increase `revision` when publishing intentional template changes.
A `recommended_version` is an installation default, never automatic tracking.

## Validate and consume

```sh
go run github.com/floegence/redeven-service-templates/cmd/validate-template@v0.7.0 --current ./my-template
```

Without `--current`, the validator also accepts supported historical sources.
Its JSON result reports source and effective versions, default locale, and the
whole-directory SHA-256. Runtime validation is authoritative: schema-valid data
must still satisfy asset, semantic, platform, and permission rules.

The Go `template` package exports the current typed execution specification,
`Read`, `ReadDirectory`, `NormalizeSpec`, `GitHubClient`, and `Snapshot`. The
npm-format `@floegence/redeven-service-templates` SDK is published as an immutable
GitHub Release tarball with generated TypeScript declarations and JSON Schemas.
It provides Desktop acquisition and the same directory transfer format and
digest. The SDK has no package dependencies. Install the release asset with a
lockfile; never wire sibling source repositories into product builds.

## Compatibility contract

| Original entrypoint | Document | Execution input | Effective versions |
| --- | --- | --- | --- |
| `template.json` | 1 | 3 | document 4 / execution 7 |
| `template.json` | 2 | 4–6 | document 4 / execution 7 |
| `redeven-service-template.json` | 3 | 6 | document 4 / execution 7 |
| `redeven-service-template.json` | 4 | 7 | document 4 / execution 7 |

Historical readers strictly identify the original structure before applying
contiguous, deterministic data adapters. Document 1's release default becomes
`recommended_version`; retired source tag filters remain retired as specified
by the published document 2 / execution 4 contract. Execution 4 to 5 adds no
implicit opening behavior. Execution 5's startup-output opening declaration
becomes the equivalent private-output after-start and open hooks in execution 6.
The literal prefix remains data, including quotes and shell metacharacters.
Existing parameter, health, lifecycle, resource, and permission data survives.
Older source documents retain their historical `en-US` localization fallback.

Compatibility is in memory only. Never rewrite originals, store a second
normalized execution definition, or trigger source updates, app upgrades,
reinstallation, or service restarts merely to adapt a format. There is one
current executor. Older formats cannot grant new privileges. Unknown future
versions, malformed historical fields, and simultaneous entrypoints fail clearly
without altering source files. The current document cannot use the legacy name.

Every supported historical format is a permanent compatibility commitment.
Frozen released input bytes and their checksums under `template/testdata/history`
remain in the release gate. New formats retain old schemas/readers and add
explicit adaptation steps and behavioral tests. Pure data adapters belong here;
service execution and database lineage migration do not.

## Opening source contract

Execution 7 declares exactly one opening source: a fixed `endpoint.path`
(default `/`), a Host `open_script`, or `startup_url: {"line_prefix": "dsh web: "}`.
A dynamic source cannot declare a fixed path. Container and Compose sources are
read-only output declarations and never grant host script execution. Host
startup-output sources require `private_file` output without an after-start hook.

`ParseStartupURL` extracts the first whitespace-delimited complete HTTP(S) URL
after an exact line prefix, ignoring trailing LAN descriptions. It accepts only
one verified launch's output, bounded to 16 MiB and 64 KiB per line. The host
verifies scheme, loopback address, port, resource ownership, and launch generation
before saving private path/query data. Missing logs require an explicit restart;
entry preparation never restarts or upgrades an application. Errors contain no
output, URLs, or tokens. Source compatibility adaptation never changes runtime
configuration or applied instance identity.

## GitHub source contract

Unpinned sources and credentialed requests resolve repository, ref, and directory
to an exact commit through the GitHub HTTPS API. Public market selections already
carry a repository ID, commit SHA and directory SHA-256; both SDKs acquire those
anonymous pinned sources in one request to the exact commit archive on
`codeload.github.com`, without consuming REST API quota. The repository ID is
retained from the selected expectation, not independently re-observed by the
archive path. Commit metadata and the complete directory digest must match.
There is no automatic retry, API fallback, moving-ref substitution or credential
forwarding to the archive host. They do not use `git`, download Release assets, install service
packages, or execute scripts. Repository, directory, and declaration links work;
an omitted ref uses GitHub's actual default branch. Root templates and immediate
`templates/` children can be discovered for selection. Public and private
repositories without a pinned expectation use the API; a private token needs repository Contents read
access and is ephemeral. It is sent only to `api.github.com`, with redirects
rejected, and never appears in snapshots or safe error messages.

Desktop acquires a snapshot locally and transfers it over the authenticated
Runtime connection. Alternatively, Runtime acquires it directly using a token
provided for that request. Both paths validate the same original bytes, portable
relative paths, executable modes, and digest. A snapshot is source data, not proof
that GitHub approved the contents: Runtime always revalidates it before use.

Published limits: 1,024 files, 2 MiB per file, 16 MiB in total, 1,024 UTF-8 bytes
per relative path, 32 directory levels, and 100 discovery candidates. Reject
symlinks, submodules, Git LFS pointers, case-insensitive path collisions,
file/directory collisions, traversal, and incomplete API results. Retain only
regular Git modes `100644` and `100755`. No `.git` history is needed. Archive acquisition also bounds the compressed body
to 64 MiB, decompressed tar to 128 MiB and scanned entries to 100,000. Archives
are parsed in memory without filesystem extraction; original regular-file modes
are normalized to Git executable/non-executable modes before digest validation.
Unsupported or oversized archives fail explicitly; they never widen source scope.

Directory SHA-256 hashes UTF-8 byte-sorted records of
`path + NUL + mode + NUL + lowercase-SHA256(file-bytes) + LF`. All files count,
including localizations, icons, and scripts. Changes outside the selected
directory do not change this identity. Registry metadata lives outside originals.
Hosts namespace imported identities by repository, save the ref/path/commit,
and switch complete verified directories atomically after explicit user review.
They never check or update external templates in the background.

## Build and publish

```sh
go run ./cmd/generate-contracts
go run ./cmd/build-catalog --check-registry
go run ./cmd/build-catalog --verify
go run ./cmd/generate-contracts --verify
go test ./...
node --test sdk/*.test.cjs
```

The official compiled catalog retains its existing bundle schema 2 for existing
consumers; source document 4 is independently versioned. Generation validates
sources through the public reader and adds official catalog policy. The OCI
preflight verifies each exact recommendation and architecture digest against its
registry before publication. Generated outputs are deterministic and committed.

Before publishing a changed Host recommendation, a separate read-only runner builds a pinned, published Redeven commit that supports the current template format. Its ordinary Host installer, template startup command and health check must succeed for the staged exact npm version. Only the original candidate patch can proceed to publication; no installed packages or credentials are shared with the write-enabled job.

The daily/manual reviewed-release watcher checks official npm and OCI upstream
releases, validates candidates, then atomically fast-forwards main and publishes
an immutable Go module tag through `scripts/publish_catalog.sh`. It never moves
a tag or upgrades installed services. Contract and historical tests are required
for both manual and automated publication. The acquisition SDK has an independent
package version; catalog-only patches need not republish unchanged SDK bytes.

## Public market publication

Add the `redeven-service-template` GitHub repository topic to opt a public
repository into automatic discovery. Publish one root template or independent
`templates/<name>/` directories on the default branch. No registration, index
file, or Release archive is required. Keep unfinished changes on other branches.
A template directory is the publication unit: increase `revision` for every
intentional change, including helper scripts, icons and translations. A market
must reject changed bytes for an already observed revision and must not downgrade
its current recommendation. Application versions remain independent.

`InspectMarketTemplate` (or the stdin JSON `inspect-market-template` command)
derives passive catalog evidence from a verified snapshot. `SourceIdentity`
preserves the existing repository-ID/declaration-ID namespace. A source
expectation binds repository ID, exact commit and whole-directory SHA-256.
`CapturePinned` / `capturePinnedSource` fetch that commit while retaining the
explicit tracking ref; they never substitute the latest branch. Receivers must
revalidate transferred bytes against the expectation. Market metadata grants no
execution authority. Discovery and previews never run template code.

Public catalog refresh may announce a candidate; it never changes accepted
source directories or installed instances. Existing manual source acquisition
and all historical formats retain their previous behavior.
