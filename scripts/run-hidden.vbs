' 完全不顯示視窗地執行一個指令（powershell -WindowStyle Hidden 仍會閃一下視窗）。
' 工作排程用法：wscript.exe "<這個檔案>" powershell.exe -NoProfile -ExecutionPolicy Bypass -File "<腳本>" <參數…>
' 會等指令結束才結束（工作排程才看得出它還在執行），並傳回指令的結束代碼。
Option Explicit
Dim sh, cmd, i, a
Set sh = CreateObject("WScript.Shell")
cmd = ""
For i = 0 To WScript.Arguments.Count - 1
    a = WScript.Arguments(i)
    If InStr(a, " ") > 0 Or a = "" Then a = Chr(34) & a & Chr(34)
    cmd = cmd & " " & a
Next
WScript.Quit sh.Run(Trim(cmd), 0, True)
