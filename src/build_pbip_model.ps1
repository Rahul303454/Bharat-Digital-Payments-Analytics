
[CmdletBinding()]
param(
    [string]$TabularDllPath = "",
    [string]$DataModelDir = "",
    [switch]$UsePlaceholderDataModelDir,
    [string]$PlaceholderDataModelDir = "C:\path\to\Bharat-Digital-Payments-Analytics\powerbi\data_model"
)

$ErrorActionPreference = "Stop"

function Resolve-TabularDllPath {
    param([string]$ExplicitPath)

    if (-not [string]::IsNullOrWhiteSpace($ExplicitPath)) {
        if (Test-Path -LiteralPath $ExplicitPath -PathType Leaf) {
            return (Resolve-Path -LiteralPath $ExplicitPath).Path
        }
        throw "Specified -TabularDllPath was not found: $ExplicitPath"
    }

    if (-not [string]::IsNullOrWhiteSpace($env:PBI_TABULAR_DLL)) {
        if (Test-Path -LiteralPath $env:PBI_TABULAR_DLL -PathType Leaf) {
            return (Resolve-Path -LiteralPath $env:PBI_TABULAR_DLL).Path
        }
        throw "PBI_TABULAR_DLL environment variable points to a missing file: $($env:PBI_TABULAR_DLL)"
    }

    $candidates = New-Object System.Collections.Generic.List[string]
    if ($env:ProgramFiles) {
        $candidates.Add((Join-Path $env:ProgramFiles "Microsoft Power BI Desktop\bin\Microsoft.AnalysisServices.Server.Tabular.dll"))
    }
    $pf86 = ${env:ProgramFiles(x86)}
    if ($pf86) {
        $candidates.Add((Join-Path $pf86 "Microsoft Power BI Desktop\bin\Microsoft.AnalysisServices.Server.Tabular.dll"))
    }
    if ($env:LOCALAPPDATA) {
        $candidates.Add((Join-Path $env:LOCALAPPDATA "Microsoft\Power BI Desktop\bin\Microsoft.AnalysisServices.Server.Tabular.dll"))
    }

    foreach ($pbiReg in @("HKLM:\SOFTWARE\Microsoft\Microsoft Power BI Desktop\Installer", "HKLM:\SOFTWARE\WOW6432Node\Microsoft\Microsoft Power BI Desktop\Installer")) {
        try {
            $inst = Get-ItemProperty -Path $pbiReg -ErrorAction SilentlyContinue
            if ($inst -and $inst.InstallPath) {
                $candidates.Add((Join-Path (Join-Path $inst.InstallPath "bin") "Microsoft.AnalysisServices.Server.Tabular.dll"))
            }
        }
        catch {}
    }

    foreach ($regRoot in @("HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*", "HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*", "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*")) {
        try {
            $apps = Get-ItemProperty -Path $regRoot -ErrorAction SilentlyContinue | Where-Object { $_.DisplayName -like "*Power BI Desktop*" }
            foreach ($app in $apps) {
                if ($app.InstallLocation) {
                    $candidates.Add((Join-Path $app.InstallLocation "bin\Microsoft.AnalysisServices.Server.Tabular.dll"))
                }
                if ($app.DisplayIcon) {
                    $iconPath = ($app.DisplayIcon -split ",")[0].Trim('"')
                    if ($iconPath) {
                        $candidates.Add((Join-Path (Split-Path -Parent $iconPath) "Microsoft.AnalysisServices.Server.Tabular.dll"))
                    }
                }
            }
        }
        catch {}
    }

    if ($env:ProgramFiles) {
        try {
            $storeDirs = Get-ChildItem -Path (Join-Path $env:ProgramFiles "WindowsApps") -Filter "Microsoft.MicrosoftPowerBIDesktop*" -Directory -ErrorAction SilentlyContinue
            foreach ($sd in $storeDirs) {
                $candidates.Add((Join-Path $sd.FullName "bin\Microsoft.AnalysisServices.Server.Tabular.dll"))
            }
        }
        catch {}
    }

    try {
        $pbiProc = Get-Process -Name "PBIDesktop" -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($pbiProc -and $pbiProc.MainModule -and $pbiProc.MainModule.FileName) {
            $candidates.Add((Join-Path (Split-Path -Parent $pbiProc.MainModule.FileName) "Microsoft.AnalysisServices.Server.Tabular.dll"))
        }
    }
    catch {}

    foreach ($cand in ($candidates | Select-Object -Unique)) {
        if (-not [string]::IsNullOrWhiteSpace($cand) -and (Test-Path -LiteralPath $cand -PathType Leaf)) {
            return (Resolve-Path -LiteralPath $cand).Path
        }
    }

    throw "Required Microsoft.AnalysisServices.Server.Tabular.dll was not found in standard Power BI Desktop locations. Install Power BI Desktop, pass -TabularDllPath '<full-path-to-dll>', or set PBI_TABULAR_DLL."
}

$ProjectRoot = Split-Path -Parent $PSScriptRoot
$PowerBiRoot = Join-Path $ProjectRoot "powerbi"
$DefaultDataModelDir = Join-Path $PowerBiRoot "data_model"
$LocalCsvDir = if (-not [string]::IsNullOrWhiteSpace($DataModelDir)) { $DataModelDir } else { $DefaultDataModelDir }
$ParameterDataModelDir = if ($UsePlaceholderDataModelDir) { $PlaceholderDataModelDir } else { $LocalCsvDir }

$DatasetDir = Join-Path $PowerBiRoot "Bharat_Digital_Payments.Dataset"
$ReportDir = Join-Path $PowerBiRoot "Bharat_Digital_Payments.Report"
$ThemeDir = Join-Path $ReportDir "StaticResources\RegisteredResources"

$TabularDll = Resolve-TabularDllPath -ExplicitPath $TabularDllPath

if (-not (Test-Path (Join-Path $LocalCsvDir "v_monthly_payments_extended.csv"))) {
    throw "Exported CSVs not found in $LocalCsvDir. Run src/export_powerbi_data.py first."
}

Add-Type -Path $TabularDll

$DatasetPbiDir = Join-Path $DatasetDir ".pbi"
$ReportPbiDir = Join-Path $ReportDir ".pbi"
New-Item -ItemType Directory -Force -Path $DatasetDir, $DatasetPbiDir, $ReportDir, $ReportPbiDir, $ThemeDir | Out-Null

function New-Annotation {
    param([string]$Name, [string]$Value)
    $a = New-Object Microsoft.AnalysisServices.Tabular.Annotation
    $a.Name = $Name
    $a.Value = $Value
    return $a
}

function Add-Column {
    param(
        [Microsoft.AnalysisServices.Tabular.Table]$Table,
        [string]$Name,
        [Microsoft.AnalysisServices.Tabular.DataType]$DataType,
        [string]$SourceColumn = $null,
        [string]$FormatString = $null,
        [Microsoft.AnalysisServices.Tabular.AggregateFunction]$SummarizeBy = [Microsoft.AnalysisServices.Tabular.AggregateFunction]::None,
        [bool]$IsHidden = $false,
        [bool]$IsKey = $false,
        [string]$SortByColumnName = $null,
        [string]$DataCategory = $null
    )
    $col = New-Object Microsoft.AnalysisServices.Tabular.DataColumn
    $col.Name = $Name
    $col.DataType = $DataType
    $col.SourceColumn = if ($SourceColumn) { $SourceColumn } else { $Name }
    $col.SummarizeBy = $SummarizeBy
    $col.IsHidden = $IsHidden
    $col.IsKey = $IsKey
    if ($FormatString) { $col.FormatString = $FormatString }
    if ($DataCategory) { $col.DataCategory = $DataCategory }
    $col.Annotations.Add((New-Annotation -Name "SummarizationSetBy" -Value "User"))
    $Table.Columns.Add($col)
    if ($SortByColumnName) {
        $col.SortByColumn = $Table.Columns[$SortByColumnName]
    }
    return $col
}

function Add-MPartition {
    param(
        [Microsoft.AnalysisServices.Tabular.Table]$Table,
        [string]$Name,
        [string]$MExpression
    )
    $p = New-Object Microsoft.AnalysisServices.Tabular.Partition
    $p.Name = $Name
    $p.Mode = [Microsoft.AnalysisServices.Tabular.ModeType]::Import
    $src = New-Object Microsoft.AnalysisServices.Tabular.MPartitionSource
    $src.Expression = $MExpression
    $p.Source = $src
    $Table.Partitions.Add($p)
}

function Add-Measure {
    param(
        [Microsoft.AnalysisServices.Tabular.Table]$Table,
        [string]$Name,
        [string]$Expression,
        [string]$DisplayFolder,
        [string]$FormatString = "#,##0.00",
        [string]$Description = ""
    )
    $m = New-Object Microsoft.AnalysisServices.Tabular.Measure
    $m.Name = $Name
    $m.Expression = $Expression
    $m.DisplayFolder = $DisplayFolder
    $m.FormatString = $FormatString
    if ($Description) { $m.Description = $Description }
    $Table.Measures.Add($m)
}

function Add-Relationship {
    param(
        [Microsoft.AnalysisServices.Tabular.Model]$Model,
        [string]$Name,
        [string]$FromTable,
        [string]$FromColumn,
        [string]$ToTable,
        [string]$ToColumn,
        [bool]$IsActive = $true
    )
    $rel = New-Object Microsoft.AnalysisServices.Tabular.SingleColumnRelationship
    $rel.Name = $Name
    $rel.FromColumn = $Model.Tables[$FromTable].Columns[$FromColumn]
    $rel.ToColumn = $Model.Tables[$ToTable].Columns[$ToColumn]
    $rel.FromCardinality = [Microsoft.AnalysisServices.Tabular.RelationshipEndCardinality]::Many
    $rel.ToCardinality = [Microsoft.AnalysisServices.Tabular.RelationshipEndCardinality]::One
    $rel.CrossFilteringBehavior = [Microsoft.AnalysisServices.Tabular.CrossFilteringBehavior]::OneDirection
    $rel.IsActive = $IsActive
    $Model.Relationships.Add($rel)
}

$db = New-Object Microsoft.AnalysisServices.Tabular.Database
$db.Name = "Bharat_Digital_Payments"
$db.CompatibilityLevel = 1606

$model = New-Object Microsoft.AnalysisServices.Tabular.Model
$model.Culture = "en-US"
$model.DefaultPowerBIDataSourceVersion = [Microsoft.AnalysisServices.Tabular.PowerBIDataSourceVersion]::PowerBI_V3
$model.SourceQueryCulture = "en-US"
$model.DataAccessOptions.LegacyRedirects = $true
$model.DataAccessOptions.ReturnErrorValuesAsNull = $true
$model.Annotations.Add((New-Annotation -Name "__PBI_TimeIntelligenceEnabled" -Value "0"))
$model.Annotations.Add((New-Annotation -Name "PBI_ProTooling" -Value '["DevMode"]'))

$paramDataDir = New-Object Microsoft.AnalysisServices.Tabular.NamedExpression
$paramDataDir.Name = "DataModelDir"
$paramDataDir.Kind = [Microsoft.AnalysisServices.Tabular.ExpressionKind]::M
$paramDataDir.Description = "Folder path containing exported Power BI CSVs (powerbi/data_model). Update via Home -> Transform data -> Edit parameters after cloning."
$paramDataDir.Expression = "`"$ParameterDataModelDir`" meta [IsParameterQuery=true, Type=`"Text`", IsParameterQueryRequired=true]"
$paramDataDir.Annotations.Add((New-Annotation -Name "PBI_NavigationStepName" -Value "Navigation"))
$paramDataDir.Annotations.Add((New-Annotation -Name "PBI_ResultType" -Value "Text"))
$model.Expressions.Add($paramDataDir)

$db.Model = $model

$tDate = New-Object Microsoft.AnalysisServices.Tabular.Table
$tDate.Name = "DimDate"
$tDate.DataCategory = "Time"
Add-Column $tDate "Date" ([Microsoft.AnalysisServices.Tabular.DataType]::DateTime) -FormatString "yyyy-MM-dd" -IsKey $true -DataCategory "PaddedDateTableDates" | Out-Null
Add-Column $tDate "MonthStart" ([Microsoft.AnalysisServices.Tabular.DataType]::DateTime) -FormatString "MMM yyyy" | Out-Null
Add-Column $tDate "MonthSort" ([Microsoft.AnalysisServices.Tabular.DataType]::Int64) -FormatString "0" -IsHidden $true | Out-Null
Add-Column $tDate "MonthLabel" ([Microsoft.AnalysisServices.Tabular.DataType]::String) -SortByColumnName "MonthSort" | Out-Null
Add-Column $tDate "CalendarYear" ([Microsoft.AnalysisServices.Tabular.DataType]::Int64) -FormatString "0" | Out-Null
Add-Column $tDate "CalendarMonthNum" ([Microsoft.AnalysisServices.Tabular.DataType]::Int64) -FormatString "0" | Out-Null
Add-Column $tDate "FiscalYearSort" ([Microsoft.AnalysisServices.Tabular.DataType]::Int64) -FormatString "0" -IsHidden $true | Out-Null
Add-Column $tDate "FiscalYear" ([Microsoft.AnalysisServices.Tabular.DataType]::String) -SortByColumnName "FiscalYearSort" | Out-Null
Add-Column $tDate "IsMonthStart" ([Microsoft.AnalysisServices.Tabular.DataType]::Boolean) | Out-Null
Add-Column $tDate "IsCompletePaymentFY" ([Microsoft.AnalysisServices.Tabular.DataType]::Boolean) | Out-Null
Add-Column $tDate "IsCompleteFraudFY" ([Microsoft.AnalysisServices.Tabular.DataType]::Boolean) | Out-Null
Add-Column $tDate "PaymentFYStatus" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tDate "FraudFYStatus" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null

$mDate = @"
let
    StartDate = #date(2019, 11, 1),
    EndDate = #date(2026, 10, 31),
    DayCount = Duration.Days(EndDate - StartDate) + 1,
    DateList = List.Dates(StartDate, DayCount, #duration(1, 0, 0, 0)),
    BaseTable = Table.FromList(DateList, Splitter.SplitByNothing(), {"Date"}, null, ExtraValues.Error),
    TypedDate = Table.TransformColumnTypes(BaseTable, {{"Date", type date}}),
    AddMonthStart = Table.AddColumn(TypedDate, "MonthStart", each Date.StartOfMonth([Date]), type date),
    AddMonthSort = Table.AddColumn(AddMonthStart, "MonthSort", each Date.Year([Date]) * 100 + Date.Month([Date]), Int64.Type),
    AddMonthLabel = Table.AddColumn(AddMonthSort, "MonthLabel", each Date.ToText([Date], "MMM yyyy", "en-US"), type text),
    AddCalYear = Table.AddColumn(AddMonthLabel, "CalendarYear", each Date.Year([Date]), Int64.Type),
    AddCalMonth = Table.AddColumn(AddCalYear, "CalendarMonthNum", each Date.Month([Date]), Int64.Type),
    AddFySort = Table.AddColumn(AddCalMonth, "FiscalYearSort", each if Date.Month([Date]) >= 4 then Date.Year([Date]) else Date.Year([Date]) - 1, Int64.Type),
    AddFy = Table.AddColumn(AddFySort, "FiscalYear", each "FY " & Text.From([FiscalYearSort]) & "-" & Text.End(Text.From([FiscalYearSort] + 1), 2), type text),
    AddIsMonthStart = Table.AddColumn(AddFy, "IsMonthStart", each [Date] = [MonthStart], type logical),
    AddIsCompletePayFY = Table.AddColumn(AddIsMonthStart, "IsCompletePaymentFY", each [FiscalYearSort] >= 2020 and [FiscalYearSort] <= 2025, type logical),
    AddIsCompleteFraudFY = Table.AddColumn(AddIsCompletePayFY, "IsCompleteFraudFY", each [FiscalYearSort] >= 2023 and [FiscalYearSort] <= 2025, type logical),
    AddPayFyStatus = Table.AddColumn(AddIsCompleteFraudFY, "PaymentFYStatus", each if [FiscalYearSort] >= 2020 and [FiscalYearSort] <= 2025 then "Complete FY (12m)" else if [FiscalYearSort] = 2019 then "Partial FY (5m: Nov-Mar)" else "Partial YTD (7m: Apr-Oct)", type text),
    AddFraudFyStatus = Table.AddColumn(AddPayFyStatus, "FraudFYStatus", each if [FiscalYearSort] >= 2023 and [FiscalYearSort] <= 2025 then "Complete FY (12m)" else if [FiscalYearSort] = 2022 then "Partial FY (7m: Sep-Mar)" else if [FiscalYearSort] = 2026 then "Partial YTD (7m: Apr-Oct)" else "No Fraud Coverage", type text)
in
    AddFraudFyStatus
"@
Add-MPartition $tDate "DimDate" $mDate
$model.Tables.Add($tDate)

$tMetric = New-Object Microsoft.AnalysisServices.Tabular.Table
$tMetric.Name = "DimMetric"
Add-Column $tMetric "metric_code" ([Microsoft.AnalysisServices.Tabular.DataType]::String) -IsKey $true | Out-Null
Add-Column $tMetric "category" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tMetric "instrument_name" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tMetric "rbi_source_part" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tMetric "rbi_item_code" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tMetric "has_rbi_equivalent" ([Microsoft.AnalysisServices.Tabular.DataType]::Int64) -FormatString "0" | Out-Null
Add-Column $tMetric "is_subtotal" ([Microsoft.AnalysisServices.Tabular.DataType]::Int64) -FormatString "0" | Out-Null
Add-Column $tMetric "is_subset" ([Microsoft.AnalysisServices.Tabular.DataType]::Int64) -FormatString "0" | Out-Null
Add-Column $tMetric "is_alias_duplicate" ([Microsoft.AnalysisServices.Tabular.DataType]::Int64) -FormatString "0" | Out-Null
Add-Column $tMetric "is_total_payments_leaf" ([Microsoft.AnalysisServices.Tabular.DataType]::Boolean) | Out-Null
Add-Column $tMetric "is_part1_leaf" ([Microsoft.AnalysisServices.Tabular.DataType]::Boolean) | Out-Null

$mMetric = @"
let
    Source = Csv.Document(File.Contents(Text.TrimEnd(DataModelDir, "\") & "\v_monthly_payments_extended.csv"), [Delimiter=",", Columns=25, Encoding=65001, QuoteStyle=QuoteStyle.Csv]),
    Promoted = Table.PromoteHeaders(Source, [PromoteAllScalars=true]),
    Selected = Table.SelectColumns(Promoted, {"metric_code", "category", "instrument_name", "rbi_item_code", "has_rbi_equivalent", "is_subtotal", "is_subset", "is_alias_duplicate"}),
    DistinctMetrics = Table.Distinct(Selected, {"metric_code"}),
    Typed = Table.TransformColumnTypes(DistinctMetrics, {
        {"metric_code", type text},
        {"category", type text},
        {"instrument_name", type text},
        {"rbi_item_code", type text},
        {"has_rbi_equivalent", Int64.Type},
        {"is_subtotal", Int64.Type},
        {"is_subset", Int64.Type},
        {"is_alias_duplicate", Int64.Type}
    }),
    AddRbiPart = Table.AddColumn(Typed, "rbi_source_part", each
        if [rbi_item_code] = null or [rbi_item_code] = "" then "Legacy CSV Only"
        else if Text.StartsWith([rbi_item_code], "A.") or Text.StartsWith([rbi_item_code], "B.") or Text.StartsWith([rbi_item_code], "TOTAL_") then "Part I"
        else "Part II", type text),
    AddLeafFlag = Table.AddColumn(AddRbiPart, "is_total_payments_leaf", each
        [rbi_source_part] = "Part I" and [rbi_item_code] <> null and Text.StartsWith([rbi_item_code], "B.") and [is_subtotal] = 0 and [is_subset] = 0 and [is_alias_duplicate] = 0, type logical),
    AddPart1Leaf = Table.AddColumn(AddLeafFlag, "is_part1_leaf", each
        [rbi_source_part] = "Part I" and [is_subtotal] = 0 and [is_subset] = 0 and [is_alias_duplicate] = 0, type logical)
in
    AddPart1Leaf
"@
Add-MPartition $tMetric "DimMetric" $mMetric
$model.Tables.Add($tMetric)

$tSnap = New-Object Microsoft.AnalysisServices.Tabular.Table
$tSnap.Name = "DimInfraSnapshot"
Add-Column $tSnap "snapshot_label" ([Microsoft.AnalysisServices.Tabular.DataType]::String) -IsKey $true | Out-Null
Add-Column $tSnap "snapshot_date" ([Microsoft.AnalysisServices.Tabular.DataType]::DateTime) -FormatString "yyyy-MM-dd" | Out-Null
Add-Column $tSnap "period_type" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tSnap "snapshot_sort" ([Microsoft.AnalysisServices.Tabular.DataType]::Int64) -FormatString "0" -IsHidden $true | Out-Null
Add-Column $tSnap "snapshot_axis_label" ([Microsoft.AnalysisServices.Tabular.DataType]::String) -SortByColumnName "snapshot_sort" | Out-Null
$tSnap.Columns["snapshot_label"].SortByColumn = $tSnap.Columns["snapshot_sort"]

$mSnap = @"
let
    Source = Csv.Document(File.Contents(Text.TrimEnd(DataModelDir, "\") & "\v_rbi_latest_infrastructure.csv"), [Delimiter=",", Columns=23, Encoding=65001, QuoteStyle=QuoteStyle.Csv]),
    Promoted = Table.PromoteHeaders(Source, [PromoteAllScalars=true]),
    Selected = Table.SelectColumns(Promoted, {"snapshot_label", "snapshot_date", "period_type"}),
    DistinctSnaps = Table.Distinct(Selected, {"snapshot_label"}),
    Typed = Table.TransformColumnTypes(DistinctSnaps, {
        {"snapshot_label", type text},
        {"snapshot_date", type date},
        {"period_type", type text}
    }),
    AddSort = Table.AddColumn(Typed, "snapshot_sort", each Date.Year([snapshot_date]) * 10000 + Date.Month([snapshot_date]) * 100 + Date.Day([snapshot_date]), Int64.Type),
    AddAxisLabel = Table.AddColumn(AddSort, "snapshot_axis_label", each Date.ToText([snapshot_date], "yyyy-MM", "en-US") & (if [period_type] = "as_on_date" then " (As on)" else ""), type text)
in
    AddAxisLabel
"@
Add-MPartition $tSnap "DimInfraSnapshot" $mSnap
$model.Tables.Add($tSnap)

$tPay = New-Object Microsoft.AnalysisServices.Tabular.Table
$tPay.Name = "FactMonthlyPayments"
Add-Column $tPay "report_month" ([Microsoft.AnalysisServices.Tabular.DataType]::DateTime) -FormatString "yyyy-MM-dd" | Out-Null
Add-Column $tPay "fiscal_year" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tPay "metric_code" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tPay "category" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tPay "instrument_name" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tPay "source_part" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tPay "rbi_item_code" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tPay "has_rbi_equivalent" ([Microsoft.AnalysisServices.Tabular.DataType]::Int64) -FormatString "0" | Out-Null
Add-Column $tPay "is_subtotal" ([Microsoft.AnalysisServices.Tabular.DataType]::Int64) -FormatString "0" | Out-Null
Add-Column $tPay "is_subset" ([Microsoft.AnalysisServices.Tabular.DataType]::Int64) -FormatString "0" | Out-Null
Add-Column $tPay "is_alias_duplicate" ([Microsoft.AnalysisServices.Tabular.DataType]::Int64) -FormatString "0" | Out-Null
Add-Column $tPay "volume_lakh" ([Microsoft.AnalysisServices.Tabular.DataType]::Double) -FormatString "#,##0.00" -SummarizeBy ([Microsoft.AnalysisServices.Tabular.AggregateFunction]::Sum) | Out-Null
Add-Column $tPay "volume_lakh_exact" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tPay "value_crore" ([Microsoft.AnalysisServices.Tabular.DataType]::Double) -FormatString "#,##0.00" -SummarizeBy ([Microsoft.AnalysisServices.Tabular.AggregateFunction]::Sum) | Out-Null
Add-Column $tPay "value_crore_exact" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tPay "volume_txns" ([Microsoft.AnalysisServices.Tabular.DataType]::Int64) -FormatString "#,##0" -SummarizeBy ([Microsoft.AnalysisServices.Tabular.AggregateFunction]::Sum) | Out-Null
Add-Column $tPay "value_paise" ([Microsoft.AnalysisServices.Tabular.DataType]::Int64) -FormatString "#,##0" | Out-Null
Add-Column $tPay "derived_volume_txns" ([Microsoft.AnalysisServices.Tabular.DataType]::Int64) -FormatString "#,##0" | Out-Null
Add-Column $tPay "derived_volume_lakh" ([Microsoft.AnalysisServices.Tabular.DataType]::Double) -FormatString "#,##0.00" | Out-Null
Add-Column $tPay "is_derived_value" ([Microsoft.AnalysisServices.Tabular.DataType]::Int64) -FormatString "0" | Out-Null
Add-Column $tPay "derivation_note" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tPay "source_name" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tPay "source_file" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tPay "report_release" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tPay "is_provisional" ([Microsoft.AnalysisServices.Tabular.DataType]::Int64) -FormatString "0" | Out-Null
Add-Column $tPay "ProvisionalStatus" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null

$mPay = @"
let
    Source = Csv.Document(File.Contents(Text.TrimEnd(DataModelDir, "\") & "\v_monthly_payments_extended.csv"), [Delimiter=",", Columns=25, Encoding=65001, QuoteStyle=QuoteStyle.Csv]),
    Promoted = Table.PromoteHeaders(Source, [PromoteAllScalars=true]),
    Typed = Table.TransformColumnTypes(Promoted, {
        {"report_month", type date},
        {"fiscal_year", type text},
        {"metric_code", type text},
        {"category", type text},
        {"instrument_name", type text},
        {"source_part", type text},
        {"rbi_item_code", type text},
        {"has_rbi_equivalent", Int64.Type},
        {"is_subtotal", Int64.Type},
        {"is_subset", Int64.Type},
        {"is_alias_duplicate", Int64.Type},
        {"volume_lakh", type number},
        {"volume_lakh_exact", type text},
        {"value_crore", type number},
        {"value_crore_exact", type text},
        {"volume_txns", Int64.Type},
        {"value_paise", Int64.Type},
        {"derived_volume_txns", Int64.Type},
        {"derived_volume_lakh", type number},
        {"is_derived_value", Int64.Type},
        {"derivation_note", type text},
        {"source_name", type text},
        {"source_file", type text},
        {"report_release", type text},
        {"is_provisional", Int64.Type}
    }),
    AddProvStatus = Table.AddColumn(Typed, "ProvisionalStatus", each if [is_provisional] = 1 then "Provisional (Aug-Oct 2026)" else "Finalized / CSV", type text)
in
    AddProvStatus
"@
Add-MPartition $tPay "FactMonthlyPayments" $mPay
$model.Tables.Add($tPay)

$tFraud = New-Object Microsoft.AnalysisServices.Tabular.Table
$tFraud.Name = "FactFrauds"
Add-Column $tFraud "report_release" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tFraud "is_latest_release" ([Microsoft.AnalysisServices.Tabular.DataType]::Int64) -FormatString "0" | Out-Null
Add-Column $tFraud "is_provisional" ([Microsoft.AnalysisServices.Tabular.DataType]::Int64) -FormatString "0" | Out-Null
Add-Column $tFraud "report_month" ([Microsoft.AnalysisServices.Tabular.DataType]::DateTime) -FormatString "yyyy-MM-dd" | Out-Null
Add-Column $tFraud "fiscal_year" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tFraud "raw_month_label" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tFraud "month_label_corrected" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tFraud "label_was_corrected" ([Microsoft.AnalysisServices.Tabular.DataType]::Int64) -FormatString "0" | Out-Null
Add-Column $tFraud "fraud_volume_lakh" ([Microsoft.AnalysisServices.Tabular.DataType]::Double) -FormatString "#,##0.000" -SummarizeBy ([Microsoft.AnalysisServices.Tabular.AggregateFunction]::Sum) | Out-Null
Add-Column $tFraud "fraud_volume_lakh_exact" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tFraud "fraud_value_crore" ([Microsoft.AnalysisServices.Tabular.DataType]::Double) -FormatString "#,##0.00" -SummarizeBy ([Microsoft.AnalysisServices.Tabular.AggregateFunction]::Sum) | Out-Null
Add-Column $tFraud "fraud_value_crore_exact" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tFraud "one_in_x_fraudulent" ([Microsoft.AnalysisServices.Tabular.DataType]::Double) -FormatString "#,##0.00" | Out-Null
Add-Column $tFraud "one_in_x_exact" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tFraud "fts_raw" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tFraud "fts_bps" ([Microsoft.AnalysisServices.Tabular.DataType]::Double) -FormatString "0.0000" | Out-Null
Add-Column $tFraud "fts_bps_exact" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tFraud "volume_unit" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tFraud "value_unit" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tFraud "fts_unit" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tFraud "source_part" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tFraud "source_sheet" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tFraud "source_row" ([Microsoft.AnalysisServices.Tabular.DataType]::Int64) -FormatString "0" | Out-Null
Add-Column $tFraud "source_name" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tFraud "source_file" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tFraud "ProvisionalStatus" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null

$mFraud = @"
let
    Source = Csv.Document(File.Contents(Text.TrimEnd(DataModelDir, "\") & "\v_rbi_latest_frauds.csv"), [Delimiter=",", Columns=25, Encoding=65001, QuoteStyle=QuoteStyle.Csv]),
    Promoted = Table.PromoteHeaders(Source, [PromoteAllScalars=true]),
    Typed = Table.TransformColumnTypes(Promoted, {
        {"report_release", type text},
        {"is_latest_release", Int64.Type},
        {"is_provisional", Int64.Type},
        {"report_month", type date},
        {"fiscal_year", type text},
        {"raw_month_label", type text},
        {"month_label_corrected", type text},
        {"label_was_corrected", Int64.Type},
        {"fraud_volume_lakh", type number},
        {"fraud_volume_lakh_exact", type text},
        {"fraud_value_crore", type number},
        {"fraud_value_crore_exact", type text},
        {"one_in_x_fraudulent", type number},
        {"one_in_x_exact", type text},
        {"fts_raw", type text},
        {"fts_bps", type number},
        {"fts_bps_exact", type text},
        {"volume_unit", type text},
        {"value_unit", type text},
        {"fts_unit", type text},
        {"source_part", type text},
        {"source_sheet", type text},
        {"source_row", Int64.Type},
        {"source_name", type text},
        {"source_file", type text}
    }),
    AddProvStatus = Table.AddColumn(Typed, "ProvisionalStatus", each if [is_provisional] = 1 then "Provisional (Aug-Oct 2026)" else "Finalized", type text)
in
    AddProvStatus
"@
Add-MPartition $tFraud "FactFrauds" $mFraud
$model.Tables.Add($tFraud)

$tInfra = New-Object Microsoft.AnalysisServices.Tabular.Table
$tInfra.Name = "FactInfrastructure"
Add-Column $tInfra "report_release" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tInfra "is_latest_release" ([Microsoft.AnalysisServices.Tabular.DataType]::Int64) -FormatString "0" | Out-Null
Add-Column $tInfra "is_provisional" ([Microsoft.AnalysisServices.Tabular.DataType]::Int64) -FormatString "0" | Out-Null
Add-Column $tInfra "period_type" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tInfra "snapshot_label" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tInfra "snapshot_date" ([Microsoft.AnalysisServices.Tabular.DataType]::DateTime) -FormatString "yyyy-MM-dd" | Out-Null
Add-Column $tInfra "item_code" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tInfra "item_name" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tInfra "original_label" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tInfra "is_subtotal" ([Microsoft.AnalysisServices.Tabular.DataType]::Int64) -FormatString "0" | Out-Null
Add-Column $tInfra "footnote_flags" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tInfra "footnote_notes" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tInfra "infra_count_lakh" ([Microsoft.AnalysisServices.Tabular.DataType]::Double) -FormatString "#,##0.00" | Out-Null
Add-Column $tInfra "infra_count_lakh_exact" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tInfra "unit" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tInfra "source_part" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tInfra "source_sheet" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tInfra "source_row" ([Microsoft.AnalysisServices.Tabular.DataType]::Int64) -FormatString "0" | Out-Null
Add-Column $tInfra "source_cell" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tInfra "is_formula" ([Microsoft.AnalysisServices.Tabular.DataType]::Int64) -FormatString "0" | Out-Null
Add-Column $tInfra "missing_cached_formula" ([Microsoft.AnalysisServices.Tabular.DataType]::Int64) -FormatString "0" | Out-Null
Add-Column $tInfra "source_name" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tInfra "source_file" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tInfra "ItemHierarchyRole" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tInfra "display_item_name" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null

$mInfra = @"
let
    Source = Csv.Document(File.Contents(Text.TrimEnd(DataModelDir, "\") & "\v_rbi_latest_infrastructure.csv"), [Delimiter=",", Columns=23, Encoding=65001, QuoteStyle=QuoteStyle.Csv]),
    Promoted = Table.PromoteHeaders(Source, [PromoteAllScalars=true]),
    Typed = Table.TransformColumnTypes(Promoted, {
        {"report_release", type text},
        {"is_latest_release", Int64.Type},
        {"is_provisional", Int64.Type},
        {"period_type", type text},
        {"snapshot_label", type text},
        {"snapshot_date", type date},
        {"item_code", type text},
        {"item_name", type text},
        {"original_label", type text},
        {"is_subtotal", Int64.Type},
        {"footnote_flags", type text},
        {"footnote_notes", type text},
        {"infra_count_lakh", type number},
        {"infra_count_lakh_exact", type text},
        {"unit", type text},
        {"source_part", type text},
        {"source_sheet", type text},
        {"source_row", Int64.Type},
        {"source_cell", type text},
        {"is_formula", Int64.Type},
        {"missing_cached_formula", Int64.Type},
        {"source_name", type text},
        {"source_file", type text}
    }),
    AddRole = Table.AddColumn(Typed, "ItemHierarchyRole", each if [is_subtotal] = 1 then "Subtotal (Parent)" else "Leaf Item", type text),
    AddDisplayName = Table.AddColumn(AddRole, "display_item_name", each if [item_code] = "2.1" then "PPI Wallets" else if [item_code] = "2.2" then "PPI Cards" else [item_name], type text)
in
    AddDisplayName
"@
Add-MPartition $tInfra "FactInfrastructure" $mInfra
$model.Tables.Add($tInfra)

$tNpci = New-Object Microsoft.AnalysisServices.Tabular.Table
$tNpci.Name = "FactNpciUpi"
Add-Column $tNpci "report_month" ([Microsoft.AnalysisServices.Tabular.DataType]::DateTime) -FormatString "yyyy-MM-dd" | Out-Null
Add-Column $tNpci "fiscal_year" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tNpci "original_month_label" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tNpci "live_banks_count" ([Microsoft.AnalysisServices.Tabular.DataType]::Int64) -FormatString "#,##0" | Out-Null
Add-Column $tNpci "volume_mn" ([Microsoft.AnalysisServices.Tabular.DataType]::Double) -FormatString "#,##0.00" -SummarizeBy ([Microsoft.AnalysisServices.Tabular.AggregateFunction]::Sum) | Out-Null
Add-Column $tNpci "volume_mn_exact" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tNpci "volume_lakh" ([Microsoft.AnalysisServices.Tabular.DataType]::Double) -FormatString "#,##0.00" -SummarizeBy ([Microsoft.AnalysisServices.Tabular.AggregateFunction]::Sum) | Out-Null
Add-Column $tNpci "volume_lakh_exact" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tNpci "value_crore" ([Microsoft.AnalysisServices.Tabular.DataType]::Double) -FormatString "#,##0.00" -SummarizeBy ([Microsoft.AnalysisServices.Tabular.AggregateFunction]::Sum) | Out-Null
Add-Column $tNpci "value_crore_exact" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tNpci "banks_unit" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tNpci "volume_unit" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tNpci "value_unit" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tNpci "value_currency_assumed" ([Microsoft.AnalysisServices.Tabular.DataType]::Int64) -FormatString "0" | Out-Null
Add-Column $tNpci "value_unit_note" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tNpci "raw_banks_text" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tNpci "raw_volume_text" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tNpci "raw_value_text" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tNpci "had_trailing_whitespace" ([Microsoft.AnalysisServices.Tabular.DataType]::Int64) -FormatString "0" | Out-Null
Add-Column $tNpci "trailing_whitespace_fields" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tNpci "original_month_header" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tNpci "original_banks_header" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tNpci "original_volume_header" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tNpci "original_value_header" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tNpci "source_sheet" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tNpci "source_row" ([Microsoft.AnalysisServices.Tabular.DataType]::Int64) -FormatString "0" | Out-Null
Add-Column $tNpci "source_name" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tNpci "source_file" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null

$mNpci = @"
let
    Source = Csv.Document(File.Contents(Text.TrimEnd(DataModelDir, "\") & "\npci_upi_monthly.csv"), [Delimiter=",", Columns=28, Encoding=65001, QuoteStyle=QuoteStyle.Csv]),
    Promoted = Table.PromoteHeaders(Source, [PromoteAllScalars=true]),
    Typed = Table.TransformColumnTypes(Promoted, {
        {"report_month", type date},
        {"fiscal_year", type text},
        {"original_month_label", type text},
        {"live_banks_count", Int64.Type},
        {"volume_mn", type number},
        {"volume_mn_exact", type text},
        {"volume_lakh", type number},
        {"volume_lakh_exact", type text},
        {"value_crore", type number},
        {"value_crore_exact", type text},
        {"banks_unit", type text},
        {"volume_unit", type text},
        {"value_unit", type text},
        {"value_currency_assumed", Int64.Type},
        {"value_unit_note", type text},
        {"raw_banks_text", type text},
        {"raw_volume_text", type text},
        {"raw_value_text", type text},
        {"had_trailing_whitespace", Int64.Type},
        {"trailing_whitespace_fields", type text},
        {"original_month_header", type text},
        {"original_banks_header", type text},
        {"original_volume_header", type text},
        {"original_value_header", type text},
        {"source_sheet", type text},
        {"source_row", Int64.Type},
        {"source_name", type text},
        {"source_file", type text}
    })
in
    Typed
"@
Add-MPartition $tNpci "FactNpciUpi" $mNpci
$model.Tables.Add($tNpci)

$tRec = New-Object Microsoft.AnalysisServices.Tabular.Table
$tRec.Name = "FactUpiReconciliation"
Add-Column $tRec "report_month" ([Microsoft.AnalysisServices.Tabular.DataType]::DateTime) -FormatString "yyyy-MM-dd" | Out-Null
Add-Column $tRec "fiscal_year" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tRec "original_month_label" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tRec "live_banks_count" ([Microsoft.AnalysisServices.Tabular.DataType]::Int64) -FormatString "#,##0" | Out-Null
Add-Column $tRec "npci_volume_mn" ([Microsoft.AnalysisServices.Tabular.DataType]::Double) -FormatString "#,##0.00" | Out-Null
Add-Column $tRec "npci_volume_mn_exact" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tRec "npci_volume_lakh" ([Microsoft.AnalysisServices.Tabular.DataType]::Double) -FormatString "#,##0.00" | Out-Null
Add-Column $tRec "npci_volume_lakh_exact" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tRec "csv_volume_lakh" ([Microsoft.AnalysisServices.Tabular.DataType]::Double) -FormatString "#,##0.00" | Out-Null
Add-Column $tRec "csv_volume_lakh_exact" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tRec "rbi_volume_lakh" ([Microsoft.AnalysisServices.Tabular.DataType]::Double) -FormatString "#,##0.00" | Out-Null
Add-Column $tRec "rbi_volume_lakh_exact" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tRec "npci_value_crore" ([Microsoft.AnalysisServices.Tabular.DataType]::Double) -FormatString "#,##0.00" | Out-Null
Add-Column $tRec "npci_value_crore_exact" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tRec "csv_value_crore" ([Microsoft.AnalysisServices.Tabular.DataType]::Double) -FormatString "#,##0.00" | Out-Null
Add-Column $tRec "csv_value_crore_exact" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tRec "rbi_value_crore" ([Microsoft.AnalysisServices.Tabular.DataType]::Double) -FormatString "#,##0.00" | Out-Null
Add-Column $tRec "rbi_value_crore_exact" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tRec "npci_minus_csv_vol_lakh" ([Microsoft.AnalysisServices.Tabular.DataType]::Double) -FormatString "#,##0.0000" | Out-Null
Add-Column $tRec "npci_minus_csv_val_crore" ([Microsoft.AnalysisServices.Tabular.DataType]::Double) -FormatString "#,##0.0000" | Out-Null
Add-Column $tRec "npci_minus_rbi_vol_lakh" ([Microsoft.AnalysisServices.Tabular.DataType]::Double) -FormatString "#,##0.0000" | Out-Null
Add-Column $tRec "npci_minus_rbi_val_crore" ([Microsoft.AnalysisServices.Tabular.DataType]::Double) -FormatString "#,##0.0000" | Out-Null
Add-Column $tRec "rbi_report_release" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tRec "npci_value_unit" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tRec "value_currency_assumed" ([Microsoft.AnalysisServices.Tabular.DataType]::Int64) -FormatString "0" | Out-Null
Add-Column $tRec "value_unit_note" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null

$mRec = @"
let
    Source = Csv.Document(File.Contents(Text.TrimEnd(DataModelDir, "\") & "\v_upi_source_reconciliation.csv"), [Delimiter=",", Columns=26, Encoding=65001, QuoteStyle=QuoteStyle.Csv]),
    Promoted = Table.PromoteHeaders(Source, [PromoteAllScalars=true]),
    Typed = Table.TransformColumnTypes(Promoted, {
        {"report_month", type date},
        {"fiscal_year", type text},
        {"original_month_label", type text},
        {"live_banks_count", Int64.Type},
        {"npci_volume_mn", type number},
        {"npci_volume_mn_exact", type text},
        {"npci_volume_lakh", type number},
        {"npci_volume_lakh_exact", type text},
        {"csv_volume_lakh", type number},
        {"csv_volume_lakh_exact", type text},
        {"rbi_volume_lakh", type number},
        {"rbi_volume_lakh_exact", type text},
        {"npci_value_crore", type number},
        {"npci_value_crore_exact", type text},
        {"csv_value_crore", type number},
        {"csv_value_crore_exact", type text},
        {"rbi_value_crore", type number},
        {"rbi_value_crore_exact", type text},
        {"npci_minus_csv_vol_lakh", type number},
        {"npci_minus_csv_val_crore", type number},
        {"npci_minus_rbi_vol_lakh", type number},
        {"npci_minus_rbi_val_crore", type number},
        {"rbi_report_release", type text},
        {"npci_value_unit", type text},
        {"value_currency_assumed", Int64.Type},
        {"value_unit_note", type text}
    })
in
    Typed
"@
Add-MPartition $tRec "FactUpiReconciliation" $mRec
$model.Tables.Add($tRec)

$tRefFy = New-Object Microsoft.AnalysisServices.Tabular.Table
$tRefFy.Name = "RefRbiFyPaymentSystems"
Add-Column $tRefFy "report_release" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tRefFy "is_latest_release" ([Microsoft.AnalysisServices.Tabular.DataType]::Int64) -FormatString "0" | Out-Null
Add-Column $tRefFy "is_provisional" ([Microsoft.AnalysisServices.Tabular.DataType]::Int64) -FormatString "0" | Out-Null
Add-Column $tRefFy "period_type" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tRefFy "period_label" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tRefFy "fiscal_year" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tRefFy "section" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tRefFy "subsection" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tRefFy "item_code" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tRefFy "item_name" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tRefFy "original_label" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tRefFy "is_subtotal" ([Microsoft.AnalysisServices.Tabular.DataType]::Int64) -FormatString "0" | Out-Null
Add-Column $tRefFy "is_subset" ([Microsoft.AnalysisServices.Tabular.DataType]::Int64) -FormatString "0" | Out-Null
Add-Column $tRefFy "volume_lakh" ([Microsoft.AnalysisServices.Tabular.DataType]::Double) -FormatString "#,##0.00" | Out-Null
Add-Column $tRefFy "volume_lakh_exact" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tRefFy "value_crore" ([Microsoft.AnalysisServices.Tabular.DataType]::Double) -FormatString "#,##0.00" | Out-Null
Add-Column $tRefFy "value_crore_exact" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tRefFy "source_part" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null
Add-Column $tRefFy "source_file" ([Microsoft.AnalysisServices.Tabular.DataType]::String) | Out-Null

$mRefFy = @"
let
    Source = Csv.Document(File.Contents(Text.TrimEnd(DataModelDir, "\") & "\v_rbi_latest_payment_systems.csv"), [Delimiter=",", Columns=32, Encoding=65001, QuoteStyle=QuoteStyle.Csv]),
    Promoted = Table.PromoteHeaders(Source, [PromoteAllScalars=true]),
    FiscalOnly = Table.SelectRows(Promoted, each [period_type] = "fiscal_year"),
    Selected = Table.SelectColumns(FiscalOnly, {
        "report_release", "is_latest_release", "is_provisional", "period_type", "period_label",
        "fiscal_year", "section", "subsection", "item_code", "item_name", "original_label",
        "is_subtotal", "is_subset", "volume_lakh", "volume_lakh_exact", "value_crore",
        "value_crore_exact", "source_part", "source_file"
    }),
    Typed = Table.TransformColumnTypes(Selected, {
        {"report_release", type text},
        {"is_latest_release", Int64.Type},
        {"is_provisional", Int64.Type},
        {"period_type", type text},
        {"period_label", type text},
        {"fiscal_year", type text},
        {"section", type text},
        {"subsection", type text},
        {"item_code", type text},
        {"item_name", type text},
        {"original_label", type text},
        {"is_subtotal", Int64.Type},
        {"is_subset", Int64.Type},
        {"volume_lakh", type number},
        {"volume_lakh_exact", type text},
        {"value_crore", type number},
        {"value_crore_exact", type text},
        {"source_part", type text},
        {"source_file", type text}
    })
in
    Typed
"@
Add-MPartition $tRefFy "RefRbiFyPaymentSystems" $mRefFy
$model.Tables.Add($tRefFy)

$tMeas = New-Object Microsoft.AnalysisServices.Tabular.Table
$tMeas.Name = "_Measures"
Add-Column $tMeas "_Placeholder" ([Microsoft.AnalysisServices.Tabular.DataType]::String) -IsHidden $true | Out-Null
Add-MPartition $tMeas "_Measures" 'let Source = #table(type table[_Placeholder = text], {}) in Source'

Add-Measure $tMeas "Total Payments Volume (Lakh)" 'CALCULATE(SUM(FactMonthlyPayments[volume_lakh]), DimMetric[metric_code] = "total_payments")' "01 Executive & Payments" "#,##0.00" "Official TOTAL_PAYMENTS (B.1..B.6) volume in lakh txns; excludes CCIL (A.1)."
Add-Measure $tMeas "Total Payments Value (Cr)" 'CALCULATE(SUM(FactMonthlyPayments[value_crore]), DimMetric[metric_code] = "total_payments")' "01 Executive & Payments" "₹#,##0.00" "Official TOTAL_PAYMENTS (B.1..B.6) value in INR crore; excludes CCIL (A.1)."
Add-Measure $tMeas "Total Digital Payments Volume (Lakh)" 'CALCULATE(SUM(FactMonthlyPayments[volume_lakh]), DimMetric[metric_code] = "total_digital_payments")' "01 Executive & Payments" "#,##0.00"
Add-Measure $tMeas "Total Digital Payments Value (Cr)" 'CALCULATE(SUM(FactMonthlyPayments[value_crore]), DimMetric[metric_code] = "total_digital_payments")' "01 Executive & Payments" "₹#,##0.00"
Add-Measure $tMeas "Total Retail Payments Volume (Lakh)" 'CALCULATE(SUM(FactMonthlyPayments[volume_lakh]), DimMetric[metric_code] = "total_retail_payments")' "01 Executive & Payments" "#,##0.00"
Add-Measure $tMeas "Total Retail Payments Value (Cr)" 'CALCULATE(SUM(FactMonthlyPayments[value_crore]), DimMetric[metric_code] = "total_retail_payments")' "01 Executive & Payments" "₹#,##0.00"
Add-Measure $tMeas "CCIL Volume (Lakh)" 'CALCULATE(SUM(FactMonthlyPayments[volume_lakh]), DimMetric[metric_code] = "ccil_operated_systems_all")' "01 Executive & Payments" "#,##0.00" "Isolated CCIL (A.1) clearing volume; never added into TOTAL_PAYMENTS."
Add-Measure $tMeas "CCIL Value (Cr)" 'CALCULATE(SUM(FactMonthlyPayments[value_crore]), DimMetric[metric_code] = "ccil_operated_systems_all")' "01 Executive & Payments" "₹#,##0.00" "Isolated CCIL (A.1) clearing value; never added into TOTAL_PAYMENTS."
Add-Measure $tMeas "Latest Month Total Payments Volume (Lakh)" 'VAR _MaxDate = MAX(FactMonthlyPayments[report_month]) RETURN CALCULATE([Total Payments Volume (Lakh)], DimDate[Date] = _MaxDate)' "01 Executive & Payments" "#,##0.00"
Add-Measure $tMeas "Latest Month Total Payments Value (Cr)" 'VAR _MaxDate = MAX(FactMonthlyPayments[report_month]) RETURN CALCULATE([Total Payments Value (Cr)], DimDate[Date] = _MaxDate)' "01 Executive & Payments" "₹#,##0.00"
Add-Measure $tMeas "Latest Month UPI Volume (Lakh)" 'VAR _MaxDate = MAX(FactMonthlyPayments[report_month]) RETURN CALCULATE([UPI Volume (Lakh)], DimDate[Date] = _MaxDate)' "01 Executive & Payments" "#,##0.00"
Add-Measure $tMeas "Latest Month UPI Value (Cr)" 'VAR _MaxDate = MAX(FactMonthlyPayments[report_month]) RETURN CALCULATE([UPI Value (Cr)], DimDate[Date] = _MaxDate)' "01 Executive & Payments" "₹#,##0.00"
Add-Measure $tMeas "Latest Month UPI Share of Total Volume %" 'VAR _MaxDate = MAX(FactMonthlyPayments[report_month]) RETURN CALCULATE([UPI Share of Total Volume %], DimDate[Date] = _MaxDate)' "01 Executive & Payments" "0.00%"
Add-Measure $tMeas "Total Payments Volume YoY %" 'VAR _Pairs = FILTER(VALUES(DimDate[MonthStart]), VAR _M = DimDate[MonthStart] RETURN NOT ISBLANK(CALCULATE([Total Payments Volume (Lakh)], DimDate[Date] = _M)) && NOT ISBLANK(CALCULATE([Total Payments Volume (Lakh)], DimDate[Date] = EDATE(_M, -12)))) VAR _Curr = SUMX(_Pairs, VAR _M = DimDate[MonthStart] RETURN CALCULATE([Total Payments Volume (Lakh)], DimDate[Date] = _M)) VAR _Prev = SUMX(_Pairs, VAR _M = DimDate[MonthStart] RETURN CALCULATE([Total Payments Volume (Lakh)], DimDate[Date] = EDATE(_M, -12))) RETURN IF(COUNTROWS(_Pairs) > 0 && _Prev > 0, DIVIDE(_Curr - _Prev, _Prev), BLANK())' "01 Executive & Payments" "0.00%" "Same-month matched YoY %; never compares unequal partial/full fiscal years."
Add-Measure $tMeas "Total Payments Value YoY %" 'VAR _Pairs = FILTER(VALUES(DimDate[MonthStart]), VAR _M = DimDate[MonthStart] RETURN NOT ISBLANK(CALCULATE([Total Payments Value (Cr)], DimDate[Date] = _M)) && NOT ISBLANK(CALCULATE([Total Payments Value (Cr)], DimDate[Date] = EDATE(_M, -12)))) VAR _Curr = SUMX(_Pairs, VAR _M = DimDate[MonthStart] RETURN CALCULATE([Total Payments Value (Cr)], DimDate[Date] = _M)) VAR _Prev = SUMX(_Pairs, VAR _M = DimDate[MonthStart] RETURN CALCULATE([Total Payments Value (Cr)], DimDate[Date] = EDATE(_M, -12))) RETURN IF(COUNTROWS(_Pairs) > 0 && _Prev > 0, DIVIDE(_Curr - _Prev, _Prev), BLANK())' "01 Executive & Payments" "0.00%" "Same-month matched YoY %; never compares unequal partial/full fiscal years."

Add-Measure $tMeas "Mode Volume (Lakh) Safe" 'IF(HASONEVALUE(DimMetric[metric_code]), SUM(FactMonthlyPayments[volume_lakh]), CALCULATE(SUM(FactMonthlyPayments[volume_lakh]), DimMetric[is_total_payments_leaf] = TRUE()))' "02 Payment Modes" "#,##0.00" "Uses strictly the 20 non-overlapping Part I B.* leaf instruments when unfiltered; guards against CCIL, Part II overlaps, subsets, subtotals, and aliases."
Add-Measure $tMeas "Mode Value (Cr) Safe" 'IF(HASONEVALUE(DimMetric[metric_code]), SUM(FactMonthlyPayments[value_crore]), CALCULATE(SUM(FactMonthlyPayments[value_crore]), DimMetric[is_total_payments_leaf] = TRUE()))' "02 Payment Modes" "₹#,##0.00" "Uses strictly the 20 non-overlapping Part I B.* leaf instruments when unfiltered."
Add-Measure $tMeas "Total Payments Leaf Volume (Lakh)" 'CALCULATE(SUM(FactMonthlyPayments[volume_lakh]), DimMetric[is_total_payments_leaf] = TRUE())' "02 Payment Modes" "#,##0.00" "Strictly non-overlapping 20 Part I B.* leaf instruments even at category grain."
Add-Measure $tMeas "Part I Leaf Volume (Lakh)" 'CALCULATE(SUM(FactMonthlyPayments[volume_lakh]), DimMetric[is_part1_leaf] = TRUE())' "02 Payment Modes" "#,##0.00" "Part I non-subtotal, non-subset, non-alias leaf instruments (including CCIL leaves)."
Add-Measure $tMeas "Part I Leaf Value (Cr)" 'CALCULATE(SUM(FactMonthlyPayments[value_crore]), DimMetric[is_part1_leaf] = TRUE())' "02 Payment Modes" "₹#,##0.00" "Part I non-subtotal, non-subset, non-alias leaf instruments (including CCIL leaves)."
Add-Measure $tMeas "Part I Leaf Ticket Size (INR)" 'VAR _V = [Part I Leaf Volume (Lakh)] VAR _Val = [Part I Leaf Value (Cr)] RETURN IF(_V > 0, DIVIDE(_Val * 100, _V), BLANK())' "02 Payment Modes" "₹#,##0.00"
Add-Measure $tMeas "Mode Volume YoY %" 'VAR _Pairs = FILTER(VALUES(DimDate[MonthStart]), VAR _M = DimDate[MonthStart] RETURN NOT ISBLANK(CALCULATE([Mode Volume (Lakh) Safe], DimDate[Date] = _M)) && NOT ISBLANK(CALCULATE([Mode Volume (Lakh) Safe], DimDate[Date] = EDATE(_M, -12)))) VAR _Curr = SUMX(_Pairs, VAR _M = DimDate[MonthStart] RETURN CALCULATE([Mode Volume (Lakh) Safe], DimDate[Date] = _M)) VAR _Prev = SUMX(_Pairs, VAR _M = DimDate[MonthStart] RETURN CALCULATE([Mode Volume (Lakh) Safe], DimDate[Date] = EDATE(_M, -12))) RETURN IF(COUNTROWS(_Pairs) > 0 && _Prev > 0, DIVIDE(_Curr - _Prev, _Prev), BLANK())' "02 Payment Modes" "0.00%" "Same-month matched YoY %."
Add-Measure $tMeas "Mode Value YoY %" 'VAR _Pairs = FILTER(VALUES(DimDate[MonthStart]), VAR _M = DimDate[MonthStart] RETURN NOT ISBLANK(CALCULATE([Mode Value (Cr) Safe], DimDate[Date] = _M)) && NOT ISBLANK(CALCULATE([Mode Value (Cr) Safe], DimDate[Date] = EDATE(_M, -12)))) VAR _Curr = SUMX(_Pairs, VAR _M = DimDate[MonthStart] RETURN CALCULATE([Mode Value (Cr) Safe], DimDate[Date] = _M)) VAR _Prev = SUMX(_Pairs, VAR _M = DimDate[MonthStart] RETURN CALCULATE([Mode Value (Cr) Safe], DimDate[Date] = EDATE(_M, -12))) RETURN IF(COUNTROWS(_Pairs) > 0 && _Prev > 0, DIVIDE(_Curr - _Prev, _Prev), BLANK())' "02 Payment Modes" "0.00%" "Same-month matched YoY %."
Add-Measure $tMeas "Average Ticket Size (INR)" 'VAR _Vol = SUM(FactMonthlyPayments[volume_lakh]) VAR _Val = SUM(FactMonthlyPayments[value_crore]) RETURN IF(HASONEVALUE(DimMetric[metric_code]) && _Vol > 0, DIVIDE(_Val * 100, _Vol), BLANK())' "02 Payment Modes" "₹#,##0.00"
Add-Measure $tMeas "Ecosystem Ticket Size (INR)" 'VAR _Vol = [Mode Volume (Lakh) Safe] VAR _Val = [Mode Value (Cr) Safe] RETURN IF(_Vol > 0, DIVIDE(_Val * 100, _Vol), BLANK())' "02 Payment Modes" "₹#,##0.00" "Uses safe non-overlapping basket when unfiltered or single metric when filtered."
Add-Measure $tMeas "CTS Paper Volume (Lakh)" 'CALCULATE(SUM(FactMonthlyPayments[volume_lakh]), DimMetric[metric_code] = "cts_cheques")' "02 Payment Modes" "#,##0.00"
Add-Measure $tMeas "CTS Paper Share of Total Volume %" 'DIVIDE([CTS Paper Volume (Lakh)], [Total Payments Volume (Lakh)])' "02 Payment Modes" "0.00%"
Add-Measure $tMeas "Legacy ECS Volume (Lakh)" 'CALCULATE(SUM(FactMonthlyPayments[volume_lakh]), DimMetric[has_rbi_equivalent] = 0)' "02 Payment Modes" "#,##0.00" "Legacy CSV-only ECS Credit/Debit terminating July 2026; BLANK after July 2026."
Add-Measure $tMeas "PPI Observed or Derived Volume Indicator (Lakh)" 'IF(MAX(FactMonthlyPayments[is_derived_value]) = 1, MAX(FactMonthlyPayments[derived_volume_lakh]), SUM(FactMonthlyPayments[volume_lakh]))' "02 Payment Modes" "#,##0.00" "Isolated reference measure exposing derived Sept 2023 PPI volume (6,143.16238 lakh) without altering observed NULLs."

Add-Measure $tMeas "UPI Volume (Lakh)" 'CALCULATE(SUM(FactMonthlyPayments[volume_lakh]), DimMetric[metric_code] = "upi")' "03 UPI & NPCI" "#,##0.00"
Add-Measure $tMeas "UPI Value (Cr)" 'CALCULATE(SUM(FactMonthlyPayments[value_crore]), DimMetric[metric_code] = "upi")' "03 UPI & NPCI" "₹#,##0.00"
Add-Measure $tMeas "UPI Share of Total Volume %" 'DIVIDE([UPI Volume (Lakh)], [Total Payments Volume (Lakh)])' "03 UPI & NPCI" "0.00%"
Add-Measure $tMeas "UPI Share of Total Value %" 'DIVIDE([UPI Value (Cr)], [Total Payments Value (Cr)])' "03 UPI & NPCI" "0.00%"
Add-Measure $tMeas "UPI Avg Ticket Size (INR)" 'DIVIDE([UPI Value (Cr)] * 100, [UPI Volume (Lakh)])' "03 UPI & NPCI" "₹#,##0.00"
Add-Measure $tMeas "Latest Month UPI Avg Ticket Size (INR)" 'VAR _MaxDate = MAX(FactMonthlyPayments[report_month]) RETURN CALCULATE([UPI Avg Ticket Size (INR)], DimDate[Date] = _MaxDate)' "03 UPI & NPCI" "₹#,##0.00"
Add-Measure $tMeas "NPCI UPI Volume (Mn)" 'SUM(FactNpciUpi[volume_mn])' "03 UPI & NPCI" "#,##0.00"
Add-Measure $tMeas "NPCI UPI Value (Cr, Assumed)" 'SUM(FactNpciUpi[value_crore])' "03 UPI & NPCI" "₹#,##0.00" "NPCI workbook assumes INR crore (value_currency_assumed = 1)."
Add-Measure $tMeas "NPCI Avg Ticket Size (INR)" 'DIVIDE([NPCI UPI Value (Cr, Assumed)] * 100, [NPCI UPI Volume (Mn)] * 10)' "03 UPI & NPCI" "₹#,##0.00"
Add-Measure $tMeas "NPCI Live Banks (Peak / Latest)" 'MAX(FactNpciUpi[live_banks_count])' "03 UPI & NPCI" "#,##0" "Non-additive bank count; never summed across months."
Add-Measure $tMeas "NPCI vs CSV Volume Diff (Lakh)" 'SUM(FactUpiReconciliation[npci_minus_csv_vol_lakh])' "03 UPI & NPCI" "#,##0.0000"
Add-Measure $tMeas "NPCI vs RBI Value Diff (Cr)" 'SUM(FactUpiReconciliation[npci_minus_rbi_val_crore])' "03 UPI & NPCI" "#,##0.0000"

Add-Measure $tMeas "Infra Stock at Snapshot (Lakh)" 'IF(HASONEVALUE(DimInfraSnapshot[snapshot_label]) && HASONEVALUE(FactInfrastructure[item_code]), SUM(FactInfrastructure[infra_count_lakh]), BLANK())' "04 Infrastructure" "#,##0.00" "Point-in-time stock guarded by single snapshot and single item_code."
Add-Measure $tMeas "Infra Leaf Stock (Lakh)" 'IF(HASONEVALUE(DimInfraSnapshot[snapshot_label]), CALCULATE(SUM(FactInfrastructure[infra_count_lakh]), FactInfrastructure[is_subtotal] = 0), BLANK())' "04 Infrastructure" "#,##0.00" "Sums only non-subtotal leaf infrastructure items at a single snapshot."
Add-Measure $tMeas "Digital Acceptance Leaf Stock (Lakh)" 'IF(HASONEVALUE(DimInfraSnapshot[snapshot_label]), CALCULATE(SUM(FactInfrastructure[infra_count_lakh]), FactInfrastructure[item_code] IN {"1.1", "1.2", "2.1", "2.2", "7"}), BLANK())' "04 Infrastructure" "#,##0.00" "Leaf stocks for Credit/Debit Cards, PPI Wallets/Cards, and UPI QR."
Add-Measure $tMeas "Physical Acceptance Leaf Stock (Lakh)" 'IF(HASONEVALUE(DimInfraSnapshot[snapshot_label]), CALCULATE(SUM(FactInfrastructure[infra_count_lakh]), FactInfrastructure[item_code] IN {"3.1", "3.2", "4", "5", "6"}), BLANK())' "04 Infrastructure" "#,##0.00" "Leaf stocks for Bank/White-Label ATMs, Micro ATMs, PoS Terminals, and Bharat QR."
Add-Measure $tMeas "UPI QR Stock (Lakh)" 'CALCULATE([Infra Stock at Snapshot (Lakh)], FactInfrastructure[item_code] = "7")' "04 Infrastructure" "#,##0.00"
Add-Measure $tMeas "Bharat QR Stock (Lakh)" 'CALCULATE([Infra Stock at Snapshot (Lakh)], FactInfrastructure[item_code] = "6")' "04 Infrastructure" "#,##0.00"
Add-Measure $tMeas "PoS Terminal Stock (Lakh)" 'CALCULATE([Infra Stock at Snapshot (Lakh)], FactInfrastructure[item_code] = "5")' "04 Infrastructure" "#,##0.00"
Add-Measure $tMeas "Total ATM & CRM Stock (Lakh)" 'CALCULATE([Infra Stock at Snapshot (Lakh)], FactInfrastructure[item_code] = "3")' "04 Infrastructure" "#,##0.00"
Add-Measure $tMeas "Total Cards Stock (Lakh)" 'CALCULATE([Infra Stock at Snapshot (Lakh)], FactInfrastructure[item_code] = "1")' "04 Infrastructure" "#,##0.00"
Add-Measure $tMeas "Credit vs Debit Card Ratio" 'VAR _Credit = CALCULATE([Infra Stock at Snapshot (Lakh)], FactInfrastructure[item_code] = "1.1") VAR _Debit = CALCULATE([Infra Stock at Snapshot (Lakh)], FactInfrastructure[item_code] = "1.2") RETURN DIVIDE(_Credit, _Debit)' "04 Infrastructure" "0.0000"
Add-Measure $tMeas "Latest UPI QR Stock (Lakh)" 'VAR _MaxSnap = MAX(DimInfraSnapshot[snapshot_date]) RETURN CALCULATE([UPI QR Stock (Lakh)], DimInfraSnapshot[snapshot_date] = _MaxSnap)' "04 Infrastructure" "#,##0.00"
Add-Measure $tMeas "Latest PoS Terminal Stock (Lakh)" 'VAR _MaxSnap = MAX(DimInfraSnapshot[snapshot_date]) RETURN CALCULATE([PoS Terminal Stock (Lakh)], DimInfraSnapshot[snapshot_date] = _MaxSnap)' "04 Infrastructure" "#,##0.00"
Add-Measure $tMeas "Latest ATM & CRM Stock (Lakh)" 'VAR _MaxSnap = MAX(DimInfraSnapshot[snapshot_date]) RETURN CALCULATE([Total ATM & CRM Stock (Lakh)], DimInfraSnapshot[snapshot_date] = _MaxSnap)' "04 Infrastructure" "#,##0.00"
Add-Measure $tMeas "Latest Credit vs Debit Card Ratio" 'VAR _MaxSnap = MAX(DimInfraSnapshot[snapshot_date]) RETURN CALCULATE([Credit vs Debit Card Ratio], DimInfraSnapshot[snapshot_date] = _MaxSnap)' "04 Infrastructure" "0.0000"
Add-Measure $tMeas "Infra Oct 2025 to Oct 2026 YoY %" 'VAR _Curr = CALCULATE(SUM(FactInfrastructure[infra_count_lakh]), DimInfraSnapshot[snapshot_date] = DATE(2026, 10, 1)) VAR _Prev = CALCULATE(SUM(FactInfrastructure[infra_count_lakh]), DimInfraSnapshot[snapshot_date] = DATE(2025, 10, 1)) RETURN IF(HASONEVALUE(FactInfrastructure[item_code]) && NOT ISBLANK(_Curr) && NOT ISBLANK(_Prev), DIVIDE(_Curr - _Prev, _Prev), BLANK())' "04 Infrastructure" "0.00%"
Add-Measure $tMeas "Contextual Monthly UPI Txns per UPI QR" 'VAR _SnapDate = SELECTEDVALUE(DimInfraSnapshot[snapshot_date]) VAR _PeriodType = SELECTEDVALUE(DimInfraSnapshot[period_type]) VAR _QR = CALCULATE([Infra Stock at Snapshot (Lakh)], FactInfrastructure[item_code] = "7") VAR _UpiVol = CALCULATE([UPI Volume (Lakh)], TREATAS({_SnapDate}, DimDate[Date])) RETURN IF(_PeriodType = "monthly" && NOT ISBLANK(_QR) && NOT ISBLANK(_UpiVol), DIVIDE(_UpiVol, _QR), BLANK())' "04 Infrastructure" "0.00" "Contextual stock-to-flow indicator for monthly snapshots only; NOT a direct utilization rate."
Add-Measure $tMeas "Contextual Monthly Card PoS Txns per PoS" 'VAR _SnapDate = SELECTEDVALUE(DimInfraSnapshot[snapshot_date]) VAR _PeriodType = SELECTEDVALUE(DimInfraSnapshot[period_type]) VAR _PoS = CALCULATE([Infra Stock at Snapshot (Lakh)], FactInfrastructure[item_code] = "5") VAR _CardPosVol = CALCULATE(SUM(FactMonthlyPayments[volume_lakh]), DimMetric[metric_code] IN {"credit_card_pos", "debit_card_pos"}, TREATAS({_SnapDate}, DimDate[Date])) RETURN IF(_PeriodType = "monthly" && NOT ISBLANK(_PoS) && NOT ISBLANK(_CardPosVol), DIVIDE(_CardPosVol, _PoS), BLANK())' "04 Infrastructure" "0.00" "Contextual stock-to-flow indicator for monthly snapshots only; NOT a direct utilization rate."

Add-Measure $tMeas "Fraud Cases (Lakh)" 'SUM(FactFrauds[fraud_volume_lakh])' "05 Frauds" "#,##0.000"
Add-Measure $tMeas "Fraud Value (Cr)" 'SUM(FactFrauds[fraud_value_crore])' "05 Frauds" "₹#,##0.00"
Add-Measure $tMeas "Latest Month Fraud Cases (Lakh)" 'VAR _MaxM = MAX(FactFrauds[report_month]) RETURN CALCULATE([Fraud Cases (Lakh)], DimDate[Date] = _MaxM)' "05 Frauds" "#,##0.000"
Add-Measure $tMeas "Latest Month Fraud Value (Cr)" 'VAR _MaxM = MAX(FactFrauds[report_month]) RETURN CALCULATE([Fraud Value (Cr)], DimDate[Date] = _MaxM)' "05 Frauds" "₹#,##0.00"
Add-Measure $tMeas "Latest One-in-X Fraudulent" 'VAR _MaxM = MAX(FactFrauds[report_month]) RETURN CALCULATE(MAX(FactFrauds[one_in_x_fraudulent]), FactFrauds[report_month] = _MaxM)' "05 Frauds" "#,##0.00" "Non-additive frequency ratio evaluated at latest selected month."
Add-Measure $tMeas "Latest FTS (bps)" 'VAR _MaxM = MAX(FactFrauds[report_month]) RETURN CALCULATE(MAX(FactFrauds[fts_bps]), FactFrauds[report_month] = _MaxM)' "05 Frauds" "0.0000" "Non-additive basis-point intensity evaluated at latest selected month."
Add-Measure $tMeas "One-in-X Point Value" 'IF(HASONEVALUE(DimDate[MonthStart]), MAX(FactFrauds[one_in_x_fraudulent]), BLANK())' "05 Frauds" "#,##0.00" "Renders single-month frequency ratio cleanly without summing across months."
Add-Measure $tMeas "FTS Point Value (bps)" 'IF(HASONEVALUE(DimDate[MonthStart]), MAX(FactFrauds[fts_bps]), BLANK())' "05 Frauds" "0.0000" "Renders single-month FTS intensity cleanly without summing across months."
Add-Measure $tMeas "Fraud Cases YoY %" 'VAR _Pairs = FILTER(VALUES(DimDate[MonthStart]), VAR _M = DimDate[MonthStart] RETURN NOT ISBLANK(CALCULATE([Fraud Cases (Lakh)], DimDate[Date] = _M)) && NOT ISBLANK(CALCULATE([Fraud Cases (Lakh)], DimDate[Date] = EDATE(_M, -12)))) VAR _Curr = SUMX(_Pairs, VAR _M = DimDate[MonthStart] RETURN CALCULATE([Fraud Cases (Lakh)], DimDate[Date] = _M)) VAR _Prev = SUMX(_Pairs, VAR _M = DimDate[MonthStart] RETURN CALCULATE([Fraud Cases (Lakh)], DimDate[Date] = EDATE(_M, -12))) RETURN IF(COUNTROWS(_Pairs) > 0 && _Prev > 0, DIVIDE(_Curr - _Prev, _Prev), BLANK())' "05 Frauds" "0.00%" "Same-month matched YoY %."
Add-Measure $tMeas "Fraud Value YoY %" 'VAR _Pairs = FILTER(VALUES(DimDate[MonthStart]), VAR _M = DimDate[MonthStart] RETURN NOT ISBLANK(CALCULATE([Fraud Value (Cr)], DimDate[Date] = _M)) && NOT ISBLANK(CALCULATE([Fraud Value (Cr)], DimDate[Date] = EDATE(_M, -12)))) VAR _Curr = SUMX(_Pairs, VAR _M = DimDate[MonthStart] RETURN CALCULATE([Fraud Value (Cr)], DimDate[Date] = _M)) VAR _Prev = SUMX(_Pairs, VAR _M = DimDate[MonthStart] RETURN CALCULATE([Fraud Value (Cr)], DimDate[Date] = EDATE(_M, -12))) RETURN IF(COUNTROWS(_Pairs) > 0 && _Prev > 0, DIVIDE(_Curr - _Prev, _Prev), BLANK())' "05 Frauds" "0.00%" "Same-month matched YoY %."
Add-Measure $tMeas "Provisional Status Label" 'IF(MAX(FactFrauds[is_provisional]) = 1, "Provisional (RBI Latest Release)", "Finalized / Historical")' "05 Frauds" "@"

Add-Measure $tMeas "Ref RBI FY 2025-26 Total Payments Value (Cr)" 'CALCULATE(SUM(RefRbiFyPaymentSystems[value_crore]), RefRbiFyPaymentSystems[item_code] = "TOTAL_PAYMENTS")' "06 Governance & Parity" "₹#,##0.00" "Official disconnected FY 2025-26 RBI total from Part I."
Add-Measure $tMeas "Provisional Payment Rows" 'CALCULATE(COUNTROWS(FactMonthlyPayments), FactMonthlyPayments[is_provisional] = 1)' "06 Governance & Parity" "#,##0"

$model.Tables.Add($tMeas)

Add-Relationship $model "DimDate_to_FactMonthlyPayments" "FactMonthlyPayments" "report_month" "DimDate" "Date" $true
Add-Relationship $model "DimMetric_to_FactMonthlyPayments" "FactMonthlyPayments" "metric_code" "DimMetric" "metric_code" $true
Add-Relationship $model "DimDate_to_FactFrauds" "FactFrauds" "report_month" "DimDate" "Date" $true
Add-Relationship $model "DimDate_to_FactNpciUpi" "FactNpciUpi" "report_month" "DimDate" "Date" $true
Add-Relationship $model "DimDate_to_FactUpiReconciliation" "FactUpiReconciliation" "report_month" "DimDate" "Date" $true
Add-Relationship $model "DimInfraSnapshot_to_FactInfrastructure" "FactInfrastructure" "snapshot_label" "DimInfraSnapshot" "snapshot_label" $true
Add-Relationship $model "DimDate_to_FactInfrastructure_Inactive" "FactInfrastructure" "snapshot_date" "DimDate" "Date" $false

$tableOrder = '["DimDate","DimMetric","DimInfraSnapshot","FactMonthlyPayments","FactFrauds","FactInfrastructure","FactNpciUpi","FactUpiReconciliation","RefRbiFyPaymentSystems","_Measures"]'
$model.Annotations.Add((New-Annotation -Name "PBI_QueryOrder" -Value $tableOrder))

$serializedModel = [Microsoft.AnalysisServices.Tabular.JsonSerializer]::SerializeDatabase($db)
[System.IO.File]::WriteAllText((Join-Path $DatasetDir "model.bim"), $serializedModel, (New-Object System.Text.UTF8Encoding($false)))

$pbipJson = @'
{
  "version": "1.0",
  "artifacts": [
    {
      "report": {
        "path": "Bharat_Digital_Payments.Report"
      }
    }
  ],
  "settings": {
    "enableAutoRecovery": true
  }
}
'@
[System.IO.File]::WriteAllText((Join-Path $PowerBiRoot "Bharat_Digital_Payments.pbip"), $pbipJson, (New-Object System.Text.UTF8Encoding($false)))

$pbismJson = @'
{
  "version": "4.2",
  "settings": {}
}
'@
[System.IO.File]::WriteAllText((Join-Path $DatasetDir "definition.pbism"), $pbismJson, (New-Object System.Text.UTF8Encoding($false)))

$editorSettings = @'
{
  "version": "1.0",
  "autodetectRelationships": true,
  "parallelQueryLoading": false,
  "typeDetectionEnabled": true,
  "relationshipImportEnabled": true,
  "shouldNotifyUserOfNameConflictResolution": true
}
'@
[System.IO.File]::WriteAllText((Join-Path $DatasetPbiDir "editorSettings.json"), $editorSettings, (New-Object System.Text.UTF8Encoding($false)))

$datasetPlatform = @'
{
  "$schema": "https://developer.microsoft.com/json-schemas/fabric/gitIntegration/platformProperties/2.0.0/schema.json",
  "metadata": {
    "type": "SemanticModel",
    "displayName": "Bharat_Digital_Payments"
  },
  "config": {
    "version": "2.0",
    "logicalId": "b91a4b5d-60f2-4a2b-8d5c-019283746501"
  }
}
'@
[System.IO.File]::WriteAllText((Join-Path $DatasetDir ".platform"), $datasetPlatform, (New-Object System.Text.UTF8Encoding($false)))

$pbirJson = @'
{
  "version": "4.0",
  "datasetReference": {
    "byPath": {
      "path": "../Bharat_Digital_Payments.Dataset"
    }
  }
}
'@
[System.IO.File]::WriteAllText((Join-Path $ReportDir "definition.pbir"), $pbirJson, (New-Object System.Text.UTF8Encoding($false)))

$reportPlatform = @'
{
  "$schema": "https://developer.microsoft.com/json-schemas/fabric/gitIntegration/platformProperties/2.0.0/schema.json",
  "metadata": {
    "type": "Report",
    "displayName": "Bharat_Digital_Payments"
  },
  "config": {
    "version": "2.0",
    "logicalId": "c82b5c6e-71a3-4b3c-9e6d-019283746502"
  }
}
'@
[System.IO.File]::WriteAllText((Join-Path $ReportDir ".platform"), $reportPlatform, (New-Object System.Text.UTF8Encoding($false)))

Write-Host "Semantic model generated cleanly at $DatasetDir"
Write-Host "Tables: $($model.Tables.Count), Relationships: $($model.Relationships.Count), Measures: $($tMeas.Measures.Count)"
