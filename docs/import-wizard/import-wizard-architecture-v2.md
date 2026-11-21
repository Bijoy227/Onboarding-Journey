# Caboodle Intelligent Import System
## Production Architecture & Implementation Blueprint

**Status:** Proposed architecture  
**Scope:** CSV and XLSX imports across Caboodle  
**Objective:** Let customers upload their own spreadsheet layouts, map their columns to Caboodle's existing import templates, and reuse the existing import pipelines without rewriting their business logic.

---

## 1. Executive summary

Caboodle currently expects entity-specific import templates. Customers who have data in a different CSV/XLSX structure must manually rearrange their files before importing.

The proposed Intelligent Import System adds a reusable conversion layer:

1. The user uploads a CSV or XLSX file.
2. Python inspects the file, identifies worksheets, tables, headers, and data regions, and extracts the data.
3. Claude suggests mappings from source columns to Caboodle's existing template columns.
4. The user reviews and approves the mappings.
5. Python converts the source data into a file matching the exact existing Caboodle import template.
6. .NET sends that generated file through the existing import pipeline.
7. Existing validation, business rules, database operations, and error-reporting behavior remain in place.

**The new system is an adapter in front of existing imports. It is not a replacement for existing imports.**

### Architectural principles

- Preserve every current import workflow.
- Make the new AI-assisted flow opt-in and separately identifiable.
- Python owns file inspection, extraction, AI mapping, transformation, and template-file generation.
- .NET owns application APIs, authorization, session orchestration, and invocation of existing import handlers.
- Existing import handlers remain the authority for final validation and database writes.
- Every state and user decision is persisted so a user can leave and resume later.
- Temporary S3 objects must be deleted after the import reaches a safe terminal state, subject to the required error-report download window.
- AI suggestions must never silently become approved mappings.
- The system must recover from service restarts, worker crashes, network failures, and user inactivity.

---

## 2. Scope and non-goals

### In scope

- CSV and XLSX uploads.
- Arbitrary customer column names and column ordering.
- Multiple worksheets and multiple tables/data regions.
- Headers starting below the first row.
- Multi-row and grouped headers.
- Merged cells, blank separator rows, repeated headers, notes, and footers.
- AI-assisted source-to-template column mapping.
- User review and approval of mappings.
- Deterministic data transformations.
- Conversion into exact existing Caboodle import-template formats.
- Resumable import sessions.
- Existing .NET import execution.
- Progress tracking and polling.
- Row-level errors and downloadable error reports.
- Temporary S3 cleanup.
- Backward-compatible rollout.

### Not in scope for the first release

- Replacing or rewriting existing entity import handlers.
- Allowing Claude to write directly to Caboodle business tables.
- Allowing AI to invent missing business values.
- Guaranteeing that every ambiguous or malformed spreadsheet can be interpreted without user input.
- Replacing existing KeHE and UNFI ingestion workflows.
- Replacing existing polling with WebSockets.

---

## 3. Special case: Distributor Sales Records

This is an explicit exception to the otherwise generic template-conversion model.

### Current situation

- Caboodle currently receives distributor sales data from KeHE and UNFI.
- There are separate templates and ingestion processes for KeHE and UNFI.
- Both distributor processes save data into one shared database domain/table: **Distributor Sales Records**.

### Required future behavior

The new generic import system must introduce a **canonical Distributor Sales Record template and import process**, aligned with the actual Distributor Sales Record database domain/table.

The canonical template is the target format for user-uploaded distributor sales files. It must not be confused with the two existing distributor-specific source templates.

### Compatibility requirement

- Do not modify or replace the current KeHE import process as part of the initial AI-import rollout.
- Do not modify or replace the current UNFI import process as part of the initial AI-import rollout.
- Existing scheduled jobs, crawlers, mappings, transformations, and operational behavior must continue unchanged.
- Introduce the canonical template and process alongside the existing flows.
- Reuse existing domain/import services only after confirming that they can safely accept canonical records without changing legacy behavior.
- If a shared import handler is not safe to reuse, create a separate adapter/handler for the new canonical flow that writes through the appropriate existing domain service.
- Preserve source distributor and relevant source identifiers where the domain requires them.
- Define duplicate detection/upsert behavior explicitly. Do not assume a generic file can safely be appended without checking existing business rules.

### Suggested rollout

1. Document and test the current KeHE and UNFI flows.
2. Define the canonical Distributor Sales Record template from the database domain and actual business rules.
3. Build the new canonical import handler separately.
4. Test canonical imports against representative KeHE and UNFI data.
5. Release the new user-upload flow behind a feature flag.
6. Keep legacy ingestion running unchanged.
7. Consider consolidation only as a separate future project with its own migration and regression plan.

---

## 4. High-level architecture

```text
                         CABOODLE FRONTEND
                 Upload / Resume / Map / Review / Results
                                  |
                                  v
                         .NET CABOODLE API
              Session / Authorization / Status / Approval
                                  |
                     Create presigned S3 upload URL
                                  |
                                  v
                              PRIVATE S3
                          Original source file
                                  |
                         Upload completion
                                  |
                                  v
                         .NET CABOODLE API
                                  |
                       Internal authenticated call
                                  |
                                  v
                       PYTHON IMPORT SERVICE
             +---------------------------------------+
             | Durable background job orchestration |
             | CSV/XLSX inspection and extraction    |
             | Table and header detection            |
             | Claude layout interpretation          |
             | Claude column mapping                 |
             | Deterministic transformations          |
             | Template-compatible file generation  |
             | Preliminary validation                |
             | Error report generation               |
             +---------------------------------------+
                                  |
                       PostgreSQL state/staging
                                  |
                  Mapping review and user approval
                                  |
                                  v
                         .NET CABOODLE API
                                  |
                       Existing import handler
                                  |
                                  v
                     EXISTING CABOODLE IMPORT LOGIC
               Domain validation / references / DB writes
                                  |
                                  v
                      Existing import result/error flow
                                  |
                                  v
                         FRONTEND RESULTS

         Temporary S3 objects are cleaned up after completion
         according to the retention and recovery policy.
```

### Service ownership

| Responsibility | Owner |
|---|---|
| User-facing APIs | .NET |
| Authentication and authorization | .NET |
| Import session creation and ownership | .NET |
| Upload URL generation | .NET |
| Source file storage | S3 |
| File download and parsing | Python |
| Complex workbook interpretation | Python + Claude |
| Source-to-template mapping suggestions | Python + Claude |
| Mapping review UI | Frontend |
| Persisting approved mapping | .NET orchestration / persisted session data |
| Transforming data to Caboodle template | Python |
| Generating normalized template file | Python |
| Existing business validation | Existing .NET import handler |
| Existing database writes | Existing .NET import handler |
| Existing row-level import errors | Existing .NET import handler |
| Temporary-file cleanup orchestration | .NET workflow + cleanup worker |
| Progress display | Frontend polling .NET |

Python can perform preliminary checks to improve the review experience, but the existing .NET importer remains responsible for authoritative business validation.

---

## 5. End-to-end user journey

### Step 1 — Open the import wizard

**Frontend**
- User opens an import page.
- Selects the entity to import: Product, Store, Brand, Distributor Sales Record, etc.
- Chooses AI-assisted import and selects a CSV/XLSX file.

**.NET**
- Checks user permissions for the selected entity.
- Creates an import session.
- Generates a presigned S3 upload URL.
- Returns the session ID and upload URL.

**Python:** no work yet.

### Step 2 — Upload the file

**Frontend**
- Uploads directly to private S3 using the presigned URL.
- Notifies .NET when upload completes.

**.NET**
- Verifies that the upload belongs to the session.
- Stores S3 key and file metadata.
- Changes state to `Uploaded`.
- Submits an authenticated processing request to Python.

**Python**
- Accepts the job and queues it.
- Returns quickly; it must not hold the HTTP request open while processing the workbook.

### Step 3 — Inspect and extract the file

**Frontend**
- Displays a processing screen.
- Polls .NET for progress.

**Python**
- Downloads the original file from S3.
- Inspects workbook metadata and worksheets.
- Detects tables/data regions.
- Detects header rows and data boundaries.
- Handles merged cells, multi-row headers, blank rows, repeated headers, and multiple tables.
- Uses Claude for ambiguous layout interpretation where deterministic parsing is insufficient.
- Re-reads actual workbook cells using interpreted ranges; do not use AI-generated text as the complete dataset.
- Saves profile, extraction metadata, and extracted/staged data.
- Updates stage and progress.

**.NET:** exposes persisted progress to the frontend.

If the file is ambiguous, transition to `NeedsUserInput` rather than guessing.

### Step 4 — Review detected worksheets and tables

**Frontend**
- Shows worksheet names.
- Shows detected tables/data regions.
- Shows detected row counts and header rows.
- Lets the user choose the relevant table if multiple candidates exist.
- Lets the user correct worksheet, table range, header row(s), or data range.

**.NET:** saves the user's choices and advances the session.

**Python:** re-extracts the selected region if the user changes the selection.

### Step 5 — AI column mapping

**Python**
- Loads the target entity's template definition.
- Compares source columns and header paths against target template fields.
- Uses Claude to suggest mappings and confidence/reason information.
- Identifies unmapped source columns and required target fields with no mapping.
- Suggests only transformations from an approved transformation registry.

**Frontend**
- Displays source columns beside target template fields.
- Shows suggested mappings and confidence.
- Shows required target fields with no mapping.
- Allows users to change mappings and transformations.
- Shows source sample values.
- Requires explicit approval.

**.NET:** persists the user's approved mapping and mapping version.

### Step 6 — Transform and preview

**Python**
- Applies the approved mapping.
- Applies deterministic transformations.
- Converts values to exact target template conventions.
- Generates a normalized CSV/XLSX file matching the existing importer's expected template.
- Runs preliminary structural/type checks.
- Stores the generated file temporarily in S3 or an approved staging location.
- Stores transformation and validation summaries.

**Frontend**
- Displays a preview of generated template data.
- Displays preliminary errors and warnings.
- Allows return to mapping review.
- Requires confirmation before import.

**.NET**
- Verifies authorization and approval.
- Starts the existing entity-specific import handler with the generated file.

### Step 7 — Existing Caboodle import

**.NET**
- Invokes the existing importer for the selected entity.
- Preserves current import behavior and validation.
- Tracks the import operation and result.
- Does not create a parallel implementation of the same business rules.

**Existing import handler**
- Processes rows as it does today.
- Performs authoritative validation and reference resolution.
- Writes to existing domain tables.
- Produces row-level errors and success/failure counts using the existing mechanism.

### Step 8 — Results and cleanup

**Frontend**
- Displays final totals.
- Displays successful and failed rows.
- Provides the existing error report download experience.
- Shows completed or completed-with-errors status.

**.NET**
- Persists final results and report reference.
- Marks the session terminal.
- Starts temporary S3 cleanup when safe.

**Python**
- Generates a supplemental report only if needed; reuse the existing report output where possible.

---

## 6. Resumable import sessions and persisted state

Resuming an import is a first-class requirement. A user must be able to leave at any point, return later, and continue from the last safe checkpoint.

### Proposed state machine

```text
Draft
  |
  v
UploadPending
  |
  v
Uploaded
  |
  v
Queued
  |
  v
Profiling
  |
  v
Extracting
  |
  +------> NeedsUserInput
  |               |
  |               v
  |          Extracting
  v
MappingPending
  |
  v
MappingApproved
  |
  v
Transforming
  |
  v
PreviewReady
  |
  +------> NeedsUserInput
  |               |
  |               v
  |          MappingPending
  v
ReadyToImport
  |
  v
Importing
  |
  +------> Completed
  |
  +------> CompletedWithErrors
  |
  +------> Failed

Eligible non-terminal states may transition to Cancelled or Expired.
```

The exact states can be adjusted to match existing Caboodle conventions. State transitions must be validated centrally and recorded.

### What must be persisted

For every session, persist:

- Session ID.
- Tenant ID and initiating user ID.
- Entity type and import mode.
- Original file name, size, content type, checksum, S3 key, and upload timestamp.
- Current state, stage, progress, last successful checkpoint, and last error.
- Detected worksheets and table regions.
- Selected worksheet/table/range.
- Detected source columns and sample metadata.
- AI mapping suggestions and their version.
- User-approved mappings and mapping version.
- Transformation configuration.
- Generated template file reference and checksum.
- Validation summary.
- Existing .NET import operation identifier.
- Success/failure totals.
- Error report reference.
- Created/updated/last activity/completed/expiry timestamps.
- Cleanup state.
- Audit events and user decisions.

Do not rely on Python process memory, local temporary files, or an in-process background task as the only record of progress.

### Resume behavior

1. Frontend requests the user's import sessions from .NET.
2. .NET returns sessions the user is authorized to access.
3. User opens an in-progress session.
4. Frontend requests session details and current state.
5. .NET returns the last persisted checkpoint and available actions.
6. Frontend resumes at the appropriate screen.
7. If a source or generated file is still required, .NET verifies availability and issues a fresh short-lived URL or asks the user to re-upload if the retention window has passed.

Examples:

| Persisted state | Resume experience |
|---|---|
| Uploaded | Queue/retry processing |
| NeedsUserInput | Return to worksheet/table selection |
| MappingPending | Return to mapping review |
| PreviewReady | Show preview and allow import confirmation |
| Importing | Show current progress; never start a duplicate import |
| Completed | Show results; do not re-execute |
| Failed | Show failure and offer only safe retry actions |

### Checkpointing

Persist a checkpoint after each meaningful stage, not after every cell:

- File uploaded and checksum verified.
- Workbook profile completed.
- Extraction completed.
- User selected table.
- Mapping suggestions generated.
- Mapping approved.
- Template conversion completed.
- Existing import started.
- Import completed.

Each checkpoint should have a version and timestamp. Reprocessing must not silently overwrite approved mappings or a completed import.

---

## 7. S3 storage and cleanup policy

The goal is to prevent temporary import files from accumulating indefinitely.

### Suggested S3 key structure

```text
caboodle-imports/
  {tenantId}/
    {sessionId}/
      source/
        original.xlsx
      generated/
        caboodle-template.csv
      reports/
        preprocessing-errors.csv
        import-errors.csv
```

Use opaque identifiers in object keys where practical. Do not put sensitive customer data in object names.

### Temporary objects

- Original uploaded file.
- Intermediate converted files.
- Generated Caboodle-compatible template file.
- Temporary previews or extracted artifacts.
- Temporary preprocessing error reports.

### Cleanup timing

Do not delete files immediately after Python finishes. The generated file may still be needed by the .NET importer, and users may need the original file to resume.

Recommended lifecycle:

1. Keep original and generated files while the session is active.
2. Keep them during `Importing`.
3. After a terminal import result is persisted, retain any result report users must download.
4. Delete original and generated working files after the importer no longer needs them.
5. Delete temporary Python artifacts.
6. Retain the final error report only for a defined download window, if users need it.
7. Delete the report after its retention period.
8. Expire abandoned sessions and clean their objects after a configured inactivity/retention period.

### Cleanup vs. user result retention

If the existing importer generates and uploads an error file that users download, preserve that experience. Do not delete the error file before users have had a reasonable opportunity to download it.

If the requirement is to delete absolutely every S3 object immediately after completion, the error report must first be downloaded or moved to another approved storage location. Otherwise the final download link will stop working.

### Reliability requirements

- Use a cleanup job that periodically finds expired/terminal sessions with remaining temporary objects.
- Make deletion idempotent.
- Record cleanup state and last cleanup attempt.
- Retry transient S3 deletion failures.
- Configure an S3 lifecycle rule as a safety net for abandoned objects.
- Do not delete objects for sessions actively importing or not at a safe terminal checkpoint.
- Retain session/audit metadata in PostgreSQL according to policy; deleting S3 files does not require deleting session history.

Suggested initial policy (confirm with product/business requirements):

| Data | Suggested retention |
|---|---|
| Original source file | Until terminal import result, then delete |
| Generated template file | Until existing importer finishes, then delete |
| Intermediate extraction files | Delete as soon as no longer needed |
| Final error report | Short configured period, e.g. 7 days |
| Session state and audit metadata | Business/audit retention policy |
| Abandoned upload | Configurable inactivity window |

Retention periods must be configurable, not hardcoded.

---

## 8. Protecting existing import workflows

This is a non-negotiable requirement.

### Additive integration

The new workflow calls the existing import handler through a stable application/service boundary. It must not replace the old import endpoint or change behavior for existing callers.

```text
NEW AI FLOW
Frontend -> .NET session -> Python conversion
         -> generated existing-template file
         -> .NET AI orchestrator
         -> existing import handler
         -> existing domain tables

EXISTING FLOW
Existing UI / Job / Crawler
         -> existing import handler
         -> existing domain tables
```

### Compatibility safeguards

- Keep existing routes and request contracts unchanged.
- Keep existing templates unchanged unless a separately reviewed migration is required.
- Keep existing import handlers unchanged for the first release.
- Introduce a separate orchestration path for AI-assisted imports.
- Add feature flags by entity and tenant.
- Use separate session IDs and idempotency keys for AI imports.
- Do not run the same session through both old and new paths.
- Regression-test existing imports before and after deployment.
- Compare output behavior for representative files.
- Monitor existing import failure rates and processing times.
- Provide a kill switch to disable AI-assisted imports without affecting legacy imports.

### Special protection for KeHE and UNFI

The existing KeHE and UNFI templates, ingestion processes, scheduled jobs, crawlers, and data mapping must continue unchanged. The new canonical Distributor Sales Record import path must be separately identifiable and independently testable.

---

## 9. Python service design

Use the existing Python service if its deployment and dependency model are suitable. Keep import processing logically separated from crawling features.

### Suggested modules

```text
python-service/
  app/
    api/
      internal_import_routes.py
    imports/
      orchestration/
        job_service.py
        state_machine.py
        checkpoint_service.py
      extraction/
        csv_extractor.py
        xlsx_extractor.py
        workbook_profiler.py
        table_detector.py
        header_detector.py
        layout_interpreter.py
      ai/
        claude_client.py
        mapping_service.py
        prompt_templates.py
        structured_schemas.py
      mapping/
        template_registry.py
        mapping_validator.py
        transformation_registry.py
      conversion/
        template_converter.py
        csv_writer.py
        xlsx_writer.py
      validation/
        structural_validator.py
        type_validator.py
      reporting/
        error_report_generator.py
      storage/
        s3_storage.py
      workers/
        import_worker.py
```

Names are illustrative; adapt to current repository conventions.

### Processing stages

1. `inspect_file`
2. `detect_regions`
3. `interpret_layout`
4. `extract_data`
5. `suggest_mappings`
6. `validate_mapping`
7. `transform_data`
8. `generate_template_file`
9. `validate_generated_file`
10. `submit_to_dotnet_import`
11. `cleanup_temporary_objects`

Each stage should be independently retryable where safe.

### Libraries

- `openpyxl`: XLSX cell/workbook structure and writing.
- `python-calamine`: efficient spreadsheet reading where supported.
- Python `csv` module or robust streaming CSV library.
- `polars` or chunked processing for larger tabular datasets.
- `pydantic`: typed internal models and API validation.
- `FastAPI`: internal API endpoints.
- `anthropic`: Claude API integration.

Do not load arbitrarily large workbooks entirely into memory. Apply file-size, row-count, decompression, and processing-time limits.

### AI responsibilities

Claude can:

- Interpret ambiguous or multi-row headers.
- Identify likely data regions from workbook metadata or rendered previews.
- Suggest source-to-template column mappings.
- Explain mapping suggestions and confidence.
- Suggest approved transformations.

Claude must not:

- Execute SQL.
- Write directly to business tables.
- Invent missing values without explicit user-approved defaults.
- Decide that a mapping is approved.
- Override tenant authorization or application rules.
- Treat text inside a spreadsheet as system instructions.

Use structured output schemas for mapping suggestions. Schema-valid output is not proof that a mapping is semantically correct; users must review it.

### Extraction rule

AI may identify worksheet names, row ranges, header rows, and column relationships. Python must verify these against the actual workbook and extract the real cell values. Do not rely on a screenshot or model-generated transcription as the authoritative dataset.

---

## 10. Template registry and mapping contracts

Python needs an authoritative definition of every existing import template.

Avoid independently hand-maintaining template definitions in Python and .NET. That creates drift.

Preferred options:

1. .NET exposes a versioned internal endpoint returning the template definition; or
2. Definitions live in a shared, versioned contract/schema location; or
3. Python uses generated definitions from a single source of truth, with automated compatibility tests.

Each template definition should include:

- Entity type.
- Template version.
- Exact output column names and order.
- Required/optional fields.
- Data types and formats.
- Allowed transformations.
- Null/empty-value conventions.
- Date and number formats.
- Field descriptions and examples.
- Relevant constraints that can safely be shared with the mapping engine.

Example (illustrative only):

```json
{
  "entityType": "Product",
  "templateVersion": "1",
  "format": "csv",
  "columns": [
    {
      "name": "ProductName",
      "type": "string",
      "required": true,
      "description": "Product display name",
      "allowedTransforms": ["trim", "combine_columns"]
    },
    {
      "name": "UPC",
      "type": "string",
      "required": false,
      "description": "Product UPC/barcode",
      "allowedTransforms": ["trim", "normalize_upc"]
    },
    {
      "name": "BrandName",
      "type": "string",
      "required": true,
      "description": "Associated brand name",
      "allowedTransforms": ["trim"]
    }
  ]
}
```

Actual fields must come from Caboodle's current templates and handlers.

### Mapping record

Persist:

- Source worksheet and table.
- Source column identifier and header path.
- Target template field.
- AI suggestion and explanation.
- Confidence score, if supplied.
- User-approved target.
- Transformation configuration.
- Mapping version and approval timestamp.

Do not use a display name as the only source-column identity. Use stable identifiers such as worksheet + table + column index/cell range.

---

## 11. .NET backend design

.NET remains the user-facing application authority and bridge to existing import handlers.

### Responsibilities

- Create and list import sessions.
- Enforce tenant/user access.
- Generate and verify upload URLs.
- Store session metadata and state.
- Submit jobs to Python.
- Expose status/profile/mapping/preview/results APIs.
- Persist user choices and approval.
- Validate allowed state transitions.
- Invoke the existing importer.
- Track existing import operation IDs.
- Coordinate cleanup.
- Expose secure, authorized report downloads.

### Suggested API contracts

Routes are illustrative; align them with Caboodle's routing conventions.

| Method | Endpoint | Purpose |
|---|---|---|
| POST | `/api/v1/import-sessions` | Create session |
| GET | `/api/v1/import-sessions` | List resumable sessions |
| GET | `/api/v1/import-sessions/{id}` | Get session details |
| POST | `/api/v1/import-sessions/{id}/upload-url` | Generate upload URL |
| POST | `/api/v1/import-sessions/{id}/upload-complete` | Confirm upload |
| GET | `/api/v1/import-sessions/{id}/status` | Poll status/progress |
| GET | `/api/v1/import-sessions/{id}/profile` | Get detected file structure |
| PUT | `/api/v1/import-sessions/{id}/selection` | Save worksheet/table selection |
| GET | `/api/v1/import-sessions/{id}/mapping` | Get mapping |
| PUT | `/api/v1/import-sessions/{id}/mapping` | Save mapping edits |
| POST | `/api/v1/import-sessions/{id}/mapping/approve` | Approve mapping |
| GET | `/api/v1/import-sessions/{id}/preview` | Get converted data preview |
| POST | `/api/v1/import-sessions/{id}/import` | Confirm/start existing import |
| GET | `/api/v1/import-sessions/{id}/results` | Get final results |
| POST | `/api/v1/import-sessions/{id}/cancel` | Cancel eligible session |
| POST | `/api/v1/import-sessions/{id}/retry` | Retry eligible failed stage |

Internal Python endpoints must not be exposed to the browser.

### Internal Python API

A minimal internal API is preferable:

- `POST /internal/imports/{sessionId}/process`
- `POST /internal/imports/{sessionId}/resume`
- `POST /internal/imports/{sessionId}/cancel`

The processing request should be asynchronous and idempotent.

.NET should call Python with a session ID and trusted metadata. Python should retrieve canonical session and file information from trusted persisted records rather than trusting arbitrary user-provided tenant IDs or S3 keys.

---

## 12. Frontend experience

### Main import screen

- Select import entity.
- Choose standard import or AI-assisted import, if both are available.
- Upload file.
- Display supported formats and size limits.

### Session list / resume

Display entity, original file name, created/updated date, current stage, progress, status, and available actions. Only show sessions the current user is authorized to access.

### File analysis screen

- Processing progress and current stage.
- Detected worksheet/table count.
- Request user input if multiple plausible tables or ambiguous headers are found.

### Mapping screen

- Source column.
- Sample values.
- Suggested Caboodle template field.
- Confidence/explanation.
- Editable target selection.
- Transformation selection.
- Required-field warnings.
- Unused source-column list.
- Explicit approval action.

### Preview screen

- Preview generated Caboodle template data.
- Preliminary validation issues.
- Valid/invalid row counts.
- Back-to-mapping action.
- Confirm import action.

### Results screen

- Total rows.
- Imported rows.
- Failed rows.
- Existing error report download.
- Final status.
- Session history.

---

## 13. Persistence and database design

The precise schema should follow Caboodle's existing database conventions. This is a logical model; do not create every table separately if equivalent structures already exist.

### Core session record: `ImportSessions`

Suggested fields:

- `Id`
- `TenantId`
- `CreatedBy`
- `EntityType`
- `ImportMode`
- `Status`
- `CurrentStage`
- `ProgressPercentage`
- `OriginalFileName`
- `OriginalFileKey`
- `OriginalFileSize`
- `OriginalFileChecksum`
- `GeneratedFileKey`
- `GeneratedFileChecksum`
- `TemplateVersion`
- `MappingVersion`
- `SelectedWorksheet`
- `SelectedTableRange`
- `ExistingImportOperationId`
- `TotalRows`
- `SuccessfulRows`
- `FailedRows`
- `ErrorReportKey`
- `LastErrorCode`
- `LastErrorMessage`
- `LastCheckpoint`
- `CreatedAt`
- `UpdatedAt`
- `LastActivityAt`
- `CompletedAt`
- `ExpiresAt`
- `CleanupStatus`
- `CleanedAt`

### Supporting logical records

| Record | Purpose |
|---|---|
| ImportEvents | Append-only state and audit history |
| ImportWorksheets | Detected worksheet metadata |
| ImportTables | Detected table regions and selection |
| ImportColumns | Source column metadata and sample values |
| ImportMappings | AI suggestions and user-approved mappings |
| ImportStagingRows | Extracted/normalized data, if staging is needed |
| ImportValidationIssues | Preliminary validation results |
| ImportJobAttempts | Worker attempts and retry information |
| ImportArtifacts | S3 keys, artifact types, checksums, retention |
| ImportResults | Final result summary and existing importer references |

Use tenant-scoped indexes and enforce access checks in the application layer. Avoid storing full raw customer data in event logs or AI audit logs.

### Staging storage decision

For smaller imports, a generated template file can be the handoff artifact. For larger imports, use database staging or chunked files so Python does not need to hold the entire dataset in memory.

Choose one canonical handoff mechanism per entity/importer and document its limits.

---

## 14. Polling and progress

Continue using the existing polling mechanism.

Example response:

```json
{
  "sessionId": "session-id",
  "status": "Extracting",
  "stage": "WorksheetAnalysis",
  "progressPercentage": 35,
  "message": "Analyzing worksheet 2 of 5",
  "updatedAt": "2026-11-21T12:00:00Z",
  "statistics": {
    "totalWorksheets": 5,
    "processedWorksheets": 2,
    "totalRowsDetected": 12000,
    "extractedRows": 4200
  },
  "availableActions": ["cancel"]
}
```

Progress should represent measured work where possible. If an exact percentage is unknown, show the stage and an indeterminate progress indicator rather than a misleading percentage.

Polling should be scoped to active sessions and back off when a session is waiting for user input or has reached a terminal state.

---

## 15. Reliability, retries, and idempotency

The system must tolerate Python restarts, worker crashes, duplicate API calls, S3/Claude failures, browser closure, user inactivity, importer failures, and cleanup failures.

### Requirements

- Use a durable background job queue or database-backed job/outbox pattern.
- Do not rely solely on FastAPI in-process background tasks for long-running production jobs.
- Every processing request must have an idempotency key, typically session ID + stage/version.
- Persist job attempts, errors, and retry timing.
- Use bounded retries with exponential backoff and jitter.
- Do not retry permanent file-format or validation errors indefinitely.
- Use a dead-letter/failure state for exhausted jobs.
- Make each stage restart from its last persisted checkpoint.
- Do not execute the actual Caboodle import twice if confirmation is retried.
- Give the existing import operation a stable idempotency/correlation identifier.
- Make S3 cleanup retryable and idempotent.

### User inactivity and expiration

- Define a configurable inactivity window.
- Warn users before an active draft expires if appropriate.
- Do not expire an import while the .NET importer is running.
- On expiration, mark the session `Expired`, clean temporary files, and retain only permitted audit metadata.
- A user may need to upload the source again if the original file has already been deleted.

---

## 16. Security and data protection

Private network access is a good foundation, but use defense in depth:

- Keep Python API private.
- Authenticate service-to-service calls.
- Use least-privilege IAM roles for S3.
- Scope file access to the session and tenant.
- Do not trust a caller-supplied S3 key without validating it against the session record.
- Enforce upload size and processing limits.
- Verify actual file type/signature; do not trust extension alone.
- Protect against malicious ZIP/XLSX decompression payloads.
- Limit worksheet, row, column, cell, and archive sizes.
- Scan uploaded files if required by organizational policy.
- Keep Claude API keys in a secrets manager.
- Send only the minimum required information to Claude.
- Treat workbook cell content as untrusted data, not instructions.
- Never allow AI output to execute SQL or arbitrary code.
- Apply tenant authorization to every status, mapping, preview, and download request.
- Use short-lived presigned URLs.
- Do not log file contents, credentials, or sensitive row values.
- Encrypt data in transit and at rest.

---

## 17. Observability and audit

Track:

- Sessions created/completed/failed/expired.
- Processing duration by stage.
- Extraction success and ambiguity rates.
- Mapping approval/edit rates.
- Claude latency, token usage, and cost per session.
- Rows and files processed.
- Existing importer duration and failure rate.
- Retry counts.
- S3 storage volume and cleanup lag.
- Expired objects and deletion failures.

Record important transitions as audit events: session created, file uploaded, extraction started/completed, table selected, mapping generated/changed/approved, conversion completed, import started/completed, report generated, files deleted, session cancelled/expired.

Audit records should identify actor (user or service), timestamp, action, session ID, and relevant version/metadata. Avoid storing raw file content.

---

## 18. Testing strategy

### Unit tests

- CSV parsing edge cases.
- XLSX worksheet and table detection.
- Multi-row headers.
- Merged cells.
- Empty and repeated headers.
- Multiple tables per worksheet.
- Date/number/boolean transformations.
- Mapping validation.
- Template output column order and formatting.
- State transition validation.
- S3 cleanup behavior.

### Integration tests

- .NET creates session and uploads to S3.
- .NET submits processing job to Python.
- Python extracts and persists results.
- User edits and approves mapping.
- Python generates a template-compatible file.
- .NET invokes existing import handler.
- Existing importer returns row-level results.
- Error report is downloadable.
- Cleanup removes temporary artifacts after the correct retention period.

### Regression tests

For every current import workflow, verify existing endpoint contracts, templates, validation behavior, database outcomes, and error report behavior remain unchanged.

### Failure/recovery tests

- Worker crashes during extraction.
- Worker crashes after saving results but before acknowledging the job.
- Claude API unavailable.
- S3 temporarily unavailable.
- User closes browser and returns.
- Duplicate process request.
- Duplicate import confirmation.
- Cleanup job interrupted.
- Source file expires before resume.
- User loses access to tenant/session.

---

## 19. Deployment and rollout

### Phase 0 — Discovery and baseline

- Inventory all existing importable entities and exact templates.
- Document each import's expected file format.
- Identify handlers that can be invoked independently of UI controllers.
- Document current error report generation and S3 behavior.
- Record current KeHE and UNFI flows and regression test cases.
- Identify existing session/job/state infrastructure that can be reused.

### Phase 1 — Contracts and session foundation

- Define canonical template schemas and versions.
- Add import session persistence.
- Add state machine and audit events.
- Add S3 upload/download handling and cleanup metadata.
- Add .NET status and session APIs.
- Add internal Python job contract.

### Phase 2 — Python extraction engine

- Implement CSV/XLSX inspection.
- Implement worksheet and table detection.
- Implement extraction and normalized representation.
- Implement ambiguous-layout user intervention.
- Implement durable background jobs and checkpoints.

### Phase 3 — AI mapping and conversion

- Integrate Claude structured mapping suggestions.
- Implement mapping review contracts.
- Implement deterministic transformations.
- Generate exact Caboodle template-compatible files.
- Add generated-file verification.

### Phase 4 — Frontend wizard

- Upload screen.
- Session list and resume.
- Processing/progress screen.
- Worksheet/table selection.
- Mapping review.
- Preview and validation.
- Import confirmation.
- Results and error download.

### Phase 5 — Existing importer integration

- Connect one low-risk entity to its existing import handler.
- Verify the generated file is accepted unchanged.
- Test error behavior and result tracking.
- Add the canonical Distributor Sales Record flow separately.
- Keep KeHE and UNFI legacy paths untouched.

### Phase 6 — Controlled release

- Feature flag by entity and tenant.
- Test internally with real, anonymized customer file samples.
- Release to a small pilot group.
- Monitor processing quality, costs, errors, and cleanup.
- Expand gradually.
- Keep a kill switch to disable the new path.

---

## 20. Decisions to finalize during repository discovery

Answer these from the actual Caboodle codebase before implementation:

1. What are all existing importable entities and their exact templates?
2. Which import handlers accept a file path/stream and can be invoked without a UI-specific controller?
3. Where is the best shared boundary for invoking existing import handlers?
4. Are there existing import session, job, or audit tables to extend?
5. What are the exact Distributor Sales Record fields, constraints, source identifiers, and duplicate rules?
6. Can the existing error report be reused as-is for AI-assisted imports?
7. Does the current importer need a local file, stream, or S3 object key?
8. What file sizes and row counts must be supported?
9. What is the required error-report download retention period?
10. What inactivity window should apply to resumable sessions?
11. Which entities should be enabled first?
12. Does the current Python service already have a durable worker/queue infrastructure suitable for import jobs?

Do not assume every suggested table or API route must be implemented exactly as written. Reuse established Caboodle patterns where they meet the requirements.

---

## 21. Recommended first vertical slice

Do not implement every entity at once.

Choose one relatively straightforward entity with a stable existing template and import handler. Complete the entire journey:

1. Create session.
2. Upload CSV/XLSX.
3. Extract source data in Python.
4. Suggest mappings with Claude.
5. Review and approve mapping.
6. Generate exact existing template format.
7. Invoke existing .NET importer.
8. Display existing results and error report.
9. Persist all states and resume the session.
10. Clean temporary S3 files safely.

After this works end-to-end, reuse the engine for other entities by adding template definitions and importer adapters.

Distributor Sales Records should be its own planned vertical slice because it has the canonical-template requirement and must coexist with the legacy KeHE/UNFI ingestion paths.

---

## 22. Final architectural decision

**Frontend**
- Uploads files.
- Lets users select tables and review mappings.
- Displays progress, errors, and results.
- Lets users resume sessions.

**.NET**
- Owns user-facing APIs, authentication, authorization, sessions, persisted state, approval, and orchestration.
- Invokes existing Caboodle import handlers.
- Preserves existing import behavior.

**Python**
- Owns CSV/XLSX inspection, complex layout extraction, Claude integration, mapping suggestions, deterministic transformations, and conversion into existing template formats.
- Uses durable workers and persisted checkpoints.

**PostgreSQL**
- Stores session state, mappings, metadata, staging data where needed, audit events, and results.

**S3**
- Stores original and generated working files temporarily.
- Retains final error reports only for the required download window.
- Cleans temporary objects through application cleanup and lifecycle safety nets.

**Existing Caboodle import pipelines**
- Remain the single source of truth for actual business validation and database writes.
- Continue serving existing callers unchanged.
- Receive generated files in the same format they already understand.

The result is a generic AI-assisted file-to-template conversion platform that makes Caboodle's existing imports easier to use while minimizing risk to the production system.
