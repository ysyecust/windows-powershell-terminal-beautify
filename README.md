# Windows PowerShell Terminal Beautify

一个偏实用的 Windows PowerShell / PowerShell 7 终端美化配置。目标不是堆满特效，而是把日常开发终端变得更清爽、更顺手。

## 效果

- 默认使用 PowerShell 7
- Oh My Posh prompt，显示目录、Git 分支、命令耗时和时间
- Nerd Font 图标支持
- `Terminal-Icons` 目录图标
- `posh-git` Git 状态增强
- `PSReadLine` 历史搜索、预测补全、菜单补全
- `zoxide` 智能目录跳转，提供 `z` 和 `zi`
- 常用别名和函数：`ll`、`la`、`mkcd`、`touch`、`which`、`repo`、`gs`、`gd`、`gl`
- 同时支持 Windows PowerShell 5.1 和 PowerShell 7
- 自动备份已有 profile 和 Windows Terminal 设置

## 安装

推荐先 clone 仓库再执行脚本：

```powershell
git clone https://github.com/ysyecust/windows-powershell-terminal-beautify.git
cd windows-powershell-terminal-beautify
powershell -ExecutionPolicy Bypass -File .\install.ps1
```

如果已经安装 PowerShell 7，也可以用：

```powershell
pwsh -ExecutionPolicy Bypass -File .\install.ps1
```

安装完成后，重新打开 Windows Terminal。

## 安装内容

脚本会通过 `winget` 安装：

- `Microsoft.PowerShell`
- `JanDeDobbeleer.OhMyPosh`
- `ajeetdsouza.zoxide`

脚本会通过 PowerShell Gallery 安装：

- `PSReadLine`
- `Terminal-Icons`
- `posh-git`

脚本会安装字体：

- `CaskaydiaCove Nerd Font Mono`

## 文件位置

共享配置：

```text
~\.config\powershell\profile.ps1
~\.config\powershell\simona.omp.json
```

入口 profile：

```text
~\Documents\PowerShell\Microsoft.PowerShell_profile.ps1
~\Documents\WindowsPowerShell\Microsoft.PowerShell_profile.ps1
```

备份目录：

```text
~\Documents\PowerShell\terminal-backups\yyyyMMdd-HHmmss
```

## 常用命令

```powershell
z <关键词>       # 智能跳转到常用目录
zi              # 交互式目录跳转
ll              # 显示当前目录，包括隐藏文件
la              # 同 ll
mkcd demo       # 创建 demo 目录并进入
touch a.txt     # 创建文件或更新时间
which git       # 查看命令路径
path            # 分行显示 PATH
repo            # 回到当前 Git 仓库根目录
gs              # git status -sb
gd              # git diff
gl              # 最近 20 条 git log
```

## 跳过部分步骤

只应用配置，不通过 `winget` 安装软件：

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1 -SkipWinget
```

不修改 Windows Terminal 设置：

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1 -SkipTerminalSettings
```

## 卸载/恢复

这个仓库不会删除你的原配置。安装前会先备份到：

```text
~\Documents\PowerShell\terminal-backups\
```

要恢复，可以把备份目录里的 profile 或 `settings.json` 放回原位置。
