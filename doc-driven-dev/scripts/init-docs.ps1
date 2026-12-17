<#
.SYNOPSIS
  在目标项目中生成文档驱动开发的 docs/ 骨架（doc-driven-dev skill）。
.EXAMPLE
  .\init-docs.ps1 -ProjectRoot D:\code\demo -ProjectName Demo -ProjectDesc "一句话定位" -Domains "组织与权限","审批流引擎"
.EXAMPLE
  .\init-docs.ps1 -ProjectRoot D:\code\demo -ProjectName Demo -Lite
#>
param(
  [Parameter(Mandatory = $true)][string]$ProjectRoot,
  [Parameter(Mandatory = $true)][string]$ProjectName,
  [string]$ProjectDesc = "（待填写：给谁用、解决什么问题、交付形态）",
  [string[]]$Domains = @(),
  [switch]$Lite,
  [switch]$Force
)

$ErrorActionPreference = 'Stop'
$tplDir = Join-Path $PSScriptRoot '..\resources\templates' | Resolve-Path
$docsDir = Join-Path $ProjectRoot 'docs'
$date = Get-Date -Format 'yyyy-MM-dd'
$utf8 = New-Object System.Text.UTF8Encoding($false)

# 兼容逗号拼接的单字符串参数（如 -Domains "A,B"）
$Domains = @($Domains | ForEach-Object { $_ -split '[,，]' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })

# ---------- 组装文档清单 ----------
$docs = New-Object System.Collections.ArrayList
function Add-Doc($title, $tpl, $desc, $readers) {
  [void]$docs.Add([pscustomobject]@{ Title = $title; Tpl = $tpl; Desc = $desc; Readers = $readers })
}
Add-Doc '总览与阅读指南'   '00-总览与阅读指南.md'     '定位、锁定决策、阅读顺序、术语、协作规则' '所有人'
Add-Doc '产品需求与功能清单' '01-产品需求与功能清单.md' '角色、入口、功能点编号与优先级'           '所有人'
Add-Doc '技术架构'         '02-技术架构.md'           '选型、仓库结构、模块划分、运行时、前端基线' '所有人'
Add-Doc '开发规范'         '03-开发规范.md'           '编码、命名、分层、错误码、日志、提交与门禁' '所有人（开工前必读）'
if (-not $Lite) {
  Add-Doc '数据模型' '04-数据模型.md' '全部数据表 DDL 与约束' '后端'
  Add-Doc '接口规范' '05-接口规范.md' '通用约定与全部接口清单' '前后端'
}
foreach ($d in $Domains) { Add-Doc $d '领域设计.md' "$d 的模型、规则、状态机与边界" '相关开发者' }
if (-not $Lite) {
  Add-Doc '部署与运维' '部署与运维.md' '安装、升级、备份、监控' '运维'
  Add-Doc '安全规范'   '安全规范.md'   '认证、加密、权限纵深、审计、限流' '所有人'
}
Add-Doc '测试与验收'       '测试与验收.md'       '测试分层、覆盖率、编号验收用例、性能标准' '所有人'
Add-Doc '任务拆解与里程碑' '任务拆解与里程碑.md' '工作包、依赖、DoD、状态' '所有人（领任务前必读）'

$i = 0
foreach ($d in $docs) {
  $d | Add-Member -NotePropertyName Num -NotePropertyValue ('{0:D2}' -f $i)
  $d | Add-Member -NotePropertyName Name -NotePropertyValue ("{0}-{1}" -f $d.Num, $d.Title)
  $i++
}
$tasksDoc = ($docs | Where-Object { $_.Title -eq '任务拆解与里程碑' }).Name
$testNum = ($docs | Where-Object { $_.Title -eq '测试与验收' }).Num

$indexRows = ($docs | ForEach-Object {
    if ($_.Num -eq '00') { "| 00 | 本文 | $($_.Desc) | $($_.Readers) |" }
    else { "| $($_.Num) | [$($_.Title)]($($_.Name).md) | $($_.Desc) | $($_.Readers) |" }
  }) -join "`r`n"

function Render($tplName, $map) {
  $text = [System.IO.File]::ReadAllText((Join-Path $tplDir $tplName), [System.Text.Encoding]::UTF8)
  foreach ($k in $map.Keys) { $text = $text.Replace("{{$k}}", [string]$map[$k]) }
  return $text
}
function Write-Doc($path, $content) {
  if ((Test-Path $path) -and -not $Force) { Write-Host "跳过（已存在）: $path"; return }
  $dir = Split-Path $path -Parent
  if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
  [System.IO.File]::WriteAllText($path, $content, $utf8)
  Write-Host "生成: $path"
}

$common = @{
  PROJECT_NAME = $ProjectName; PROJECT_DESC = $ProjectDesc; DATE = $date
  DOC_INDEX_TABLE = $indexRows; DOC_TASKS = $tasksDoc; DOC_TEST_NUM = $testNum
}

foreach ($d in $docs) {
  $map = $common.Clone(); $map.NN = $d.Num; $map.TITLE = $d.Title
  $content = Render $d.Tpl $map
  # 模板自带的固定编号标题（01~05）替换为实际编号，保证轻量模式编号连续
  $content = [regex]::Replace($content, '^# \d{2} · ', "# $($d.Num) · ")
  Write-Doc (Join-Path $docsDir "$($d.Name).md") $content
}

# 决策记录
$adrDir = Join-Path $docsDir '决策记录'
Write-Doc (Join-Path $adrDir 'README.md') (Render '决策记录README.md' $common)
$adrMap = $common.Clone(); $adrMap.SEQ = '001'; $adrMap.TITLE = '开工前架构与接口规范对齐'
Write-Doc (Join-Path $adrDir 'ADR-001-开工前架构与接口规范对齐.md') (Render 'ADR模板.md' $adrMap)

# 验收目录
$accDir = Join-Path $docsDir '验收'
Write-Doc (Join-Path $accDir 'README.md') @"
# 验收记录

- 专项记录：``WP-XX-<专项>记录.md``（环境、步骤、命令、结果、缺陷、证据）
- 阶段 / 最终报告：``WP-XX-验收报告.md``
- 截图等证据放在本目录子文件夹，报告中引用相对路径。
- Mock 测试结果不替代真实部署态验收，二者分开记录。
"@

Write-Host ""
Write-Host "完成：共 $($docs.Count) 份主文档。下一步：按 00 → 01 → 02 → 03 → 其余 → 测试与验收 → 任务拆解 的顺序填写。"
