# Counts CSV records (not text lines: review comments contain line breaks).
Get-ChildItem data/raw/*.csv | Sort-Object Name | ForEach-Object {
    $count = (Import-Csv $_.FullName -Encoding UTF8 | Measure-Object).Count
    "{0,-45} {1}" -f $_.Name, $count
}
