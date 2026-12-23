# toon_benchmark

**Dummy183 SAS v1.0 - release candidate 1**

Generate 127 clinical tables and 56 listings in RTF from the **CDISCPILOT01**
dummy ADaM snapshot. The package contains SAS source and two CSV catalogs.
It does not supply data, generated reports, a converter or a SAS runtime.

## Quick start

1. Clone this repository or extract its source archive. Keep the directory
   structure intact. Use the actual checkout directory as `CodeDir`.
2. On the machine where SAS runs, locate the input directory and create an
   empty, writable output directory. Keep the three directories separate.
3. Edit the three path assignments at the top of [01_config.sas](01_config.sas).
   Use absolute paths without surrounding quotes or trailing separators.
   Spaces are allowed; avoid commas, quotes, semicolons, parentheses and SAS
   macro triggers (`&`, `%`) in paths.
4. **Submit the entire `01_config.sas` in a fresh SAS session.** It loads
   [00_master.sas](00_master.sas) automatically. No working-directory change,
   AUTOEXEC, manual LIBNAME, Python installation or shell command is needed.
5. Save the SAS log. Check the results as described below. Reset the session
   before another submission; opening another editor tab does not reset it.

For SAS running on Windows:

```sas
%let CodeDir   = C:\Research\toon_benchmark;
%let AdamDir   = D:\Study Data\adam;
%let OutputDir = D:\Results;
%let Only      = ALL;
```

For SAS running on Linux:

```sas
%let CodeDir   = /work/research/toon_benchmark;
%let AdamDir   = /data/cdisc/adam;
%let OutputDir = /work/results;
%let Only      = ALL;
```

`CodeDir` is the directory **containing** the two top-level SAS files.
In Enterprise Guide or SAS Studio, paths refer to the SAS compute host,
not necessarily the computer displaying the editor. Copy the CSVs with
the programs and preserve file names and case.

## Requirements and inputs

- SAS 9.4 with the DATA step, macro facility, PROC SQL, MEANS, UNIVARIATE,
  REPORT, TEMPLATE and ODS RTF. Use a session that permits new libraries,
  directory creation with DLCREATEDIR and writing to WORK and the output root.
- The reference reports were generated with SAS 9.4 M7 on Linux. Windows
  path handling is supported in the code but needs validation on the target
  installation. Use compatible input encodings, fonts and SAS formats.
  The approved template requests Courier New, 9 pt, landscape and 0.75-inch
  margins. Allow several GB for RTF reports, QC datasets and SAS WORK.
- Supply the same 11 SAS datasets in one directory: **ADSL, ADAB, ADAE,
  ADCM, ADEG, ADEX, ADLB, ADMH, ADPC, ADPP, ADVS**. The driver assigns ADAM
  read-only. Do not modify the source data or add unrelated studies.
- [required_datasets.csv](metadata/required_datasets.csv) identifies the
  reference snapshot by study, row and subject counts and lists the required
  character and numeric columns. `ReferenceColumns` is descriptive; unused
  extra columns do not invalidate a dataset. A matching profile is **not**
  proof of identical data. Retain the original dataset version separately.
- [report_catalog.csv](metadata/report_catalog.csv) maps every report ID to
  its program, output filename, title, population and analysis note. Titles
  and populations are transcribed from the reference RTF headers. All jobs
  use ADSL, including those with a different primary dataset.

## Selecting reports

Change only `Only` in the configuration. `ALL` is the default. To test the
installation, first run a small selection, then start a fresh session for ALL.

```sas
%let Only = T001 T121 L033;
```

One ID is also valid. Use spaces, not commas or ranges. Selection determines
membership, not execution order. Unknown and repeated IDs stop the run.
A full run validates the 11 input profiles before generating reports. A
subset uses the existing study and selected module checks without requiring
unrelated datasets. A subset is not a substitute for full validation.

## Results and verification

Each run creates `dummy183-run-YYYYMMDDThhmmss` under `OutputDir`. Earlier
runs are not overwritten. The timestamp comes from the SAS host clock.

| Result | What to check |
| --- | --- |
| `tables/` | One RTF per selected table; 127 for ALL. |
| `listings/` | One RTF per selected listing; 56 for ALL. |
| `Run-Status.txt` | Each requested ID appears once. Match the stem plus `.rtf` to the catalog. |
| `Checks.csv` | Every check is `PASS`, with nonmissing `Observed` equal to `Expected`. |
| `qc/` | RunStatus, SuiteChecks, denominators, report-level data and analysis diagnostics. |

For ALL, look for these messages in the SAS log:

```text
NOTE: [Dummy183] Planned=183 DistinctIDs=183 FailedOrBlocked=0
NOTE: [Dummy183] 183 reports generated. Checks passed. Check Word layout separately.
```

Review errors, warnings and unexpected notes even if the messages appear.
If the log ends before the final message, verify the complete status file,
QC results and actual RTFs before accepting the run.
An aborted run can leave a partial directory without final status files.
On the reference snapshot all 183 reports are expected to be `GENERATED`;
investigate any `GENERATED-EMPTY` rather than treating it as equivalent.
`BLOCKED` or failed checks invalidate the run. Do not merge partial runs.
QC datasets can contain subject-level records. Keep them with the local run,
not in a program distribution.

## Reproducibility

In a single `ALL` run on SAS 9.4 M7 on Linux, all 183 reports were generated
and all 1,276 QC checks passed. Each RTF matched its earlier, separately
generated reference byte for byte after excluding only the RTF creation
timestamp and the program footer timestamp. The comparison covered 29,337
logical report pages, not physical pages rendered by Word.

The reference run logged 10 `ABS` notes during numeric QC for T020, T021,
T036, T038 and T040. These comparisons included non-estimable means or
standard deviations. The QC checks for those reports found no mismatches.

Compare the same input snapshot, selection and program version. Check the
report set, titles, columns, ordering, values, logical pagination and QC
results. The reference population is 306 subjects, including 254 safety
subjects (86 placebo, 72 high dose, 96 low dose by actual treatment).
There are 1,122 treatment-emergent events in 217 subjects. Report-specific
populations and denominators take precedence over these study totals.

T121 retains the 1,512 selected ADPP records in `QC.T121source`. It collapses
profiles identical across the selected fields except SRCSEQ, not merely
records with equal measurements. Expect 504 subject-parameter profiles
from 168 subjects, with 0/72/96/168 observed per parameter in placebo/high/
low/total. ADPP does not distinguish sampling intervals. Inconsistent
profiles block T121; inspect `QC.T121issues` and the log.

RTF footers intentionally show the real generation date and time. Preserve
the originals. For content comparisons, disregard only the changing run
metadata, not clinical dates. RTF byte counts, hashes, token counts, font
substitution and physical page breaks may differ by run or environment.
Check rendered pages in the intended viewer. SAS QC does not verify the
physical layout or guarantee byte-identical files.

## Troubleshooting

- **Missing module or profile:** verify the extraction, `CodeDir`, access
  permissions and filename case. Do not mix modules from different releases.
- **ADAM, QC or reserved WORK members already exist:** start a new SAS
  session. Do not delete existing user libraries to force a rerun.
- **Profile mismatch:** check the dataset version, study, keys and variable
  types against the input catalog. Do not disable checks or edit counts to
  force acceptance.
- **Cannot create output:** verify the parent directory exists, is writable
  and has sufficient free space. If the timestamp is already in use, retry
  in a fresh session at a later time.
- **Unexpected output or QC failure:** keep the full log and the run
  directory. Investigate the first diagnostic and the affected ID before
  rerunning.

Independent replication on a second SAS installation remains pending.
