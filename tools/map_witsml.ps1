param(
    [string]$Root = "Volve_WITSML Realtime drilling data\WITSML Realtime drilling data",
    [string]$OutDir = "data_map",
    [int]$MaxLogs = 0
)

$ErrorActionPreference = "Stop"
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

$resolvedRoot = (Resolve-Path $Root).Path
$logRows = New-Object System.Collections.Generic.List[object]
$curveRows = New-Object System.Collections.Generic.List[object]
$rootRows = New-Object System.Collections.Generic.List[object]

$xmlFiles = Get-ChildItem -Path $resolvedRoot -Recurse -Force -File -Filter *.xml
$processedLogs = 0

foreach ($file in $xmlFiles) {
    if ($MaxLogs -gt 0 -and $processedLogs -ge $MaxLogs) { break }

    $rel = $file.FullName.Substring($resolvedRoot.Length).TrimStart([char]'\')
    $parts = $rel.Split([char]'\')
    $objectType = if ($parts.Count -gt 2) { $parts[2] } else { "" }

    $settings = [System.Xml.XmlReaderSettings]::new()
    $settings.DtdProcessing = [System.Xml.DtdProcessing]::Ignore
    $settings.IgnoreComments = $true
    $settings.IgnoreWhitespace = $true

    $reader = $null
    try {
        $reader = [System.Xml.XmlReader]::Create($file.FullName, $settings)
        while ($reader.Read() -and $reader.NodeType -ne [System.Xml.XmlNodeType]::Element) {}
        if ($reader.EOF) { continue }

        $rootName = $reader.LocalName
        $rootRows.Add([PSCustomObject]@{
            RelativePath = $rel
            RootElement = $rootName
            SizeBytes = $file.Length
            ObjectType = $objectType
        })

        if ($rootName -ne "logs") { continue }
        $processedLogs += 1

        $current = [ordered]@{
            RelativePath = $rel
            WellFolder = $parts[0]
            WellboreFolder = if ($parts.Count -gt 1) { $parts[1] } else { "" }
            SizeBytes = $file.Length
            UidWell = ""
            UidWellbore = ""
            UidLog = ""
            NameWell = ""
            NameWellbore = ""
            LogName = ""
            ServiceCompany = ""
            IndexType = ""
            IndexCurve = ""
            StartIndex = ""
            EndIndex = ""
            Direction = ""
            MnemonicList = ""
            UnitList = ""
            CurveCount = 0
        }
        $current.UidWell = $reader.GetAttribute("uidWell")
        $current.UidWellbore = $reader.GetAttribute("uidWellbore")
        $current.UidLog = $reader.GetAttribute("uid")

        while ($reader.Read()) {
            if ($reader.NodeType -ne [System.Xml.XmlNodeType]::Element) { continue }
            $name = $reader.LocalName

            if ($name -eq "logData") { break }

            switch ($name) {
                "nameWell" { $current.NameWell = $reader.ReadElementContentAsString() }
                "nameWellbore" { $current.NameWellbore = $reader.ReadElementContentAsString() }
                "name" { $current.LogName = $reader.ReadElementContentAsString() }
                "serviceCompany" { $current.ServiceCompany = $reader.ReadElementContentAsString() }
                "indexType" { $current.IndexType = $reader.ReadElementContentAsString() }
                "indexCurve" { $current.IndexCurve = $reader.ReadElementContentAsString() }
                "startDateTimeIndex" { $current.StartIndex = $reader.ReadElementContentAsString() }
                "endDateTimeIndex" { $current.EndIndex = $reader.ReadElementContentAsString() }
                "startIndex" { $current.StartIndex = $reader.ReadElementContentAsString() }
                "endIndex" { $current.EndIndex = $reader.ReadElementContentAsString() }
                "direction" { $current.Direction = $reader.ReadElementContentAsString() }
                "logCurveInfo" {
                    $curve = [ordered]@{
                        RelativePath = $rel
                        UidLog = $current.UidLog
                        UidCurve = $reader.GetAttribute("uid")
                        Mnemonic = ""
                        Unit = ""
                        Description = ""
                        DataSource = ""
                        TypeLogData = ""
                    }
                    $curveDepth = $reader.Depth
                    while ($reader.Read()) {
                        if ($reader.NodeType -eq [System.Xml.XmlNodeType]::EndElement -and $reader.LocalName -eq "logCurveInfo" -and $reader.Depth -eq $curveDepth) { break }
                        if ($reader.NodeType -ne [System.Xml.XmlNodeType]::Element) { continue }
                        switch ($reader.LocalName) {
                            "mnemonic" { $curve.Mnemonic = $reader.ReadElementContentAsString() }
                            "unit" { $curve.Unit = $reader.ReadElementContentAsString() }
                            "curveDescription" { $curve.Description = $reader.ReadElementContentAsString() }
                            "dataSource" { $curve.DataSource = $reader.ReadElementContentAsString() }
                            "typeLogData" { $curve.TypeLogData = $reader.ReadElementContentAsString() }
                        }
                    }
                    $curveRows.Add([PSCustomObject]$curve)
                    $current.CurveCount += 1
                }
            }
        }

        if ($reader.LocalName -eq "logData") {
            while ($reader.Read()) {
                if ($reader.NodeType -ne [System.Xml.XmlNodeType]::Element) { continue }
                if ($reader.LocalName -eq "mnemonicList") { $current.MnemonicList = $reader.ReadElementContentAsString() }
                elseif ($reader.LocalName -eq "unitList") { $current.UnitList = $reader.ReadElementContentAsString() }
                elseif ($reader.LocalName -eq "data") { break }
            }
        }

        $logRows.Add([PSCustomObject]$current)
    }
    catch {
        $rootRows.Add([PSCustomObject]@{
            RelativePath = $rel
            RootElement = "PARSE_ERROR: $($_.Exception.Message)"
            SizeBytes = $file.Length
            ObjectType = $objectType
        })
    }
    finally {
        if ($null -ne $reader) { $reader.Dispose() }
    }
}

$rootRows | Export-Csv -NoTypeInformation -Path (Join-Path $OutDir "xml_root_summary.csv")
$logRows | Export-Csv -NoTypeInformation -Path (Join-Path $OutDir "log_headers.csv")
$curveRows | Export-Csv -NoTypeInformation -Path (Join-Path $OutDir "log_curves.csv")
