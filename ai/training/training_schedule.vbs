' Runs training_schedule.ps1 -Action Apply without a window: the action of the scheduled tasks that
' training_schedule.ps1 -Action Install registers. The first argument, if any, is the run folder.
Set shell = CreateObject("WScript.Shell")
here = CreateObject("Scripting.FileSystemObject").GetParentFolderName(WScript.ScriptFullName)
command = "powershell.exe -NoProfile -ExecutionPolicy Bypass -File """ & here & "\training_schedule.ps1"" -Action Apply"
If WScript.Arguments.Count > 0 Then command = command & " -RunDir """ & WScript.Arguments(0) & """"
WScript.Quit shell.Run(command, 0, True)
