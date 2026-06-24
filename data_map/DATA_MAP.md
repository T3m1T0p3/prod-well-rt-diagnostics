# Volve WITSML Realtime Drilling Data Map

Workspace root:

`C:\Users\temmy\Desktop\SDU\semester II\Machine Learning\project`

Dataset root:

`C:\Users\temmy\Desktop\SDU\semester II\Machine Learning\project\Volve_WITSML Realtime drilling data\WITSML Realtime drilling data`

## High-Level Inventory

- Original archive: `Volve_WITSML Realtime drilling data.zip`, 2.31 GiB.
- Unpacked WITSML tree: 20,087 files, 18.01 GiB.
- File types in unpacked tree:
  - XML: 18,814 files, about 18.0 GiB.
  - TXT metadata/license files: 1,273 files, less than 1 MiB.
- Data is WITSML 1.4.1.1 XML. Realtime drilling data is stored mainly in `<logs>` objects.

## Folder Structure

The dominant path pattern is:

`<well-folder>\<wellbore-id>\<object-type>\<log-id>\<index/log-channel-id>\<segment-id>\<chunk>.xml`

Examples:

- `Norway-NA-15_$47$_9-F-9 A\1\log\1\1\1\00015.xml`
- `Norway-Statoil-NO 15_$47$_9-F-15\2\log\2\3\1\00024.xml`

Common object folders:

- `log`: realtime and measured-depth logs; this is the machine-learning source.
- `message`: WITSML rig/activity messages; many tiny XML files.
- `trajectory`: directional survey/trajectory objects.
- `mudLog`, `bhaRun`, `tubular`, `rig`, `wbGeometry`: contextual WITSML objects.
- `_wellInfo`, `_wellboreInfo`: well/wellbore metadata.

## Volume By Object Type

| Object type | Files | Size MB | Notes |
| --- | ---: | ---: | --- |
| `log` | 8,282 | 18,415.13 | Main timeseries/MWD data |
| `message` | 11,151 | 11.29 | Operational messages, tiny |
| `trajectory` | 92 | 10.10 | Survey/trajectory context |
| `mudLog` | 16 | 3.44 | Mud log context |
| `tubular` | 208 | 1.56 | BHA/tubular metadata |
| other metadata | remaining | <1 | well, wellbore, rig, geometry |

## Largest Wells

| Well folder | Files | Size MB |
| --- | ---: | ---: |
| `Norway-Statoil-NO 15_$47$_9-F-1 C` | 6,985 | 3,428.70 |
| `Norway-Statoil-NO 15_$47$_9-F-11` | 4,516 | 2,926.71 |
| `Norway-Statoil-NO 15_$47$_9-F-15` | 4,029 | 2,215.91 |
| `Norway-StatoilHydro-15_$47$_9-F-10` | 297 | 1,546.79 |
| `Norway-StatoilHydro-15_$47$_9-F-4` | 263 | 1,281.23 |

## Log Anatomy

Each log XML typically contains:

- `<log>` attributes: `uidWell`, `uidWellbore`, `uid`.
- Well names: `<nameWell>`, `<nameWellbore>`, `<name>`.
- Index metadata: `<indexType>`, `<indexCurve>`, date/time or measured-depth start/end indices.
- Curve metadata: repeated `<logCurveInfo>` blocks.
- Tabular payload: `<logData><mnemonicList>...`, `<unitList>...`, repeated `<data>comma,separated,row</data>`.

The sampled logs include both:

- Time-indexed logs: `indexType = date time`, `indexCurve = TIME`.
- Depth-indexed logs: `indexType = measured depth`, `indexCurve = DEPTH`.

Common drilling/MWD/anomaly-relevant mnemonics observed:

- Depth and motion: `DMEA`, `DEPT`, `DBTM`, `BPOS`, `ROP`, `ROP5`, `ROP30s`, `RSDX`, `RSUX`.
- Load/rotation/torque: `HKLD`, `HKLD30s`, `SWOB`, `SWOB30s`, `RPM`, `RPM30s`, `TQA`, `TQ30s`.
- Pumps/flow/pressure: `SPPA`, `SPP5s`, `TFLO`, `TFLO30s`, `SPM1`, `SPM2`, `SPM3`, `SPM4`, `CHKP`.
- Mud/pit/gas: `GASA`, `MDOA`, `MWTI`, `MTOA`, `TVA`, `TVT`, tank volume curves.
- MWD/LWD diagnostics: `MWD_*`, `SHK*`, `STUCK_RT`, `DNI_*`, `SRV*`, `INC/INCL`, `AZI/AZIM`.

## Recommended First ML Slice Under 500 MB

Best first slice:

`Norway-NA-15_$47$_9-F-9 A`

Why:

- Whole well is about 326.57 MB, so it fits the 500 MB cap.
- Log payload alone is about 326.48 MB.
- It has a compact structure: 60 files total, 50 XML files.
- It contains realtime time logs with familiar drilling variables such as `ROP`, `DMEA`, `DBTM`, `HKLD`, `SWOB`, `RPM`, `SPPA`, `TFLO`, mud/gas/tank curves.

Other viable under-500 MB log slices:

| Well | Wellbore | Log size MB |
| --- | --- | ---: |
| `Norway-Statoil-NO 15_$47$_9-F-14` | `1` | 369.35 |
| `Norway-Statoil-NO 15_$47$_9-F-11` | `4` | 326.39 |
| `Norway-Statoil-NO 15_$47$_9-F-11` | `3` | 313.79 |
| `Norway-Statoil-NO 15_$47$_9-F-5` | `1` | 291.59 |
| `Norway-Statoil-15_$47$_9-F-7` | `1` | 290.26 |
| `Norway-Statoil-NO 15_$47$_9-F-12` | `1` | 267.04 |

## Generated Map Files

- `data_map/file_inventory.csv`: every unpacked file with path-derived well, wellbore, object type, size, and timestamp.
- `data_map/well_summary.csv`: total files and size by well folder.
- `data_map/object_summary.csv`: total files and size by well/wellbore/object type.
- `data_map/object_type_summary.csv`: broad size summary by object type.
- `data_map/log_headers.csv`: streaming sample of 300 log XML headers.
- `data_map/log_curves.csv`: streaming sample of curve metadata from those 300 logs.
- `tools/map_witsml.ps1`: reusable streaming XML mapper.

## Next Parsing Step

For the first modeling pass, parse only the selected 326 MB `Norway-NA-15_$47$_9-F-9 A` log XML files into a normalized tabular format:

1. Read each `<logData>` block with streaming XML.
2. Use `mnemonicList` as column names and `unitList` as unit metadata.
3. Convert blank fields to null.
4. Split time-indexed and depth-indexed logs.
5. Keep a narrow feature set first: `TIME`, `DMEA/DEPT`, `DBTM`, `ROP`, `HKLD`, `SWOB`, `RPM`, `TQA`, `SPPA`, `TFLO`, `SPM*`, `GASA`, mud density/temp, and MWD diagnostics.
6. Downsample or resample time logs to a regular interval before anomaly detection.
