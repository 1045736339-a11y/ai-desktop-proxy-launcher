Option Explicit

' Generic silent proxy-injecting launcher for Windows desktop AI apps
' Usage:
'   wscript.exe //B launch-with-proxy.vbs --app antigravity [--exe "C:\...\Antigravity.exe"] [--dry-run] [extra args...]
'   wscript.exe //B launch-with-proxy.vbs --app claude      [--exe "C:\...\claude-desktop.exe"] [--dry-run] [extra args...]

Dim sh, fso, env
Dim appName, exePath, dryRun, extraArgs, i, arg
Dim proxyEnable, proxyServer, proxyUrl, baseArgs, finalArgs, cmd

Set sh = CreateObject("WScript.Shell")
Set fso = CreateObject("Scripting.FileSystemObject")

appName = ""
exePath = ""
dryRun = False
extraArgs = ""

i = 0
Do While i < WScript.Arguments.Count
    arg = WScript.Arguments(i)
    If LCase(arg) = "--app" And i + 1 < WScript.Arguments.Count Then
        appName = LCase(Trim(WScript.Arguments(i + 1)))
        i = i + 2
    ElseIf LCase(arg) = "--exe" And i + 1 < WScript.Arguments.Count Then
        exePath = Trim(WScript.Arguments(i + 1))
        i = i + 2
    ElseIf LCase(arg) = "--dry-run" Then
        dryRun = True
        i = i + 1
    Else
        extraArgs = extraArgs & " """ & arg & """"
        i = i + 1
    End If
Loop

If Len(exePath) = 0 Then
    exePath = AutoDetectExe(appName)
End If

If Len(exePath) = 0 Or Not fso.FileExists(exePath) Then
    If dryRun Then
        WScript.Echo "ERROR=Executable not found for app: " & appName & " (" & exePath & ")"
        WScript.Quit 1
    Else
        MsgBox "Could not find executable for '" & appName & "'." & vbCrLf & _
               "Checked path: " & exePath & vbCrLf & vbCrLf & _
               "Please re-run install.ps1 with -CustomPath.", vbExclamation, "AI Desktop Proxy Launcher"
        WScript.Quit 1
    End If
End If

' Read Windows System Proxy dynamically from Registry
proxyEnable = 0
proxyServer = ""
On Error Resume Next
proxyEnable = sh.RegRead("HKCU\Software\Microsoft\Windows\CurrentVersion\Internet Settings\ProxyEnable")
proxyServer = Trim(CStr(sh.RegRead("HKCU\Software\Microsoft\Windows\CurrentVersion\Internet Settings\ProxyServer")))
On Error GoTo 0

proxyUrl = ""
If proxyEnable = 1 And Len(proxyServer) > 0 Then
    proxyUrl = ParseProxyServer(proxyServer)
End If

' App-specific default flags
baseArgs = ""
If appName = "antigravity" Then
    baseArgs = "--remote-debugging-port=0"
ElseIf appName = "claude" Then
    baseArgs = "--disable-quic"
End If

finalArgs = baseArgs

If Len(proxyUrl) > 0 Then
    Set env = sh.Environment("Process")
    env("HTTP_PROXY") = proxyUrl
    env("HTTPS_PROXY") = proxyUrl
    env("ALL_PROXY") = proxyUrl
    env("http_proxy") = proxyUrl
    env("https_proxy") = proxyUrl
    env("all_proxy") = proxyUrl
    env("NO_PROXY") = "127.0.0.1,localhost,::1"
    env("no_proxy") = "127.0.0.1,localhost,::1"
    If Len(finalArgs) > 0 Then
        finalArgs = finalArgs & " "
    End If
    finalArgs = finalArgs & "--proxy-server=""" & proxyUrl & """"
End If

If Len(extraArgs) > 0 Then
    finalArgs = Trim(finalArgs & extraArgs)
End If

If dryRun Then
    WScript.Echo "APP=" & appName
    WScript.Echo "EXE=" & exePath
    WScript.Echo "PROXY_ENABLE=" & proxyEnable
    WScript.Echo "PROXY_URL=" & proxyUrl
    WScript.Echo "ARGS=" & finalArgs
    WScript.Quit 0
End If

cmd = """" & exePath & """"
If Len(finalArgs) > 0 Then
    cmd = cmd & " " & finalArgs
End If
sh.Run cmd, 1, False

Function AutoDetectExe(name)
    Dim candidates, p, expanded
    AutoDetectExe = ""
    If name = "antigravity" Then
        candidates = Array( _
            "%LOCALAPPDATA%\Programs\antigravity\Antigravity.exe", _
            "%ProgramFiles%\antigravity\Antigravity.exe" _
        )
    ElseIf name = "claude" Then
        candidates = Array( _
            "%LOCALAPPDATA%\Microsoft\WindowsApps\claude-desktop.exe", _
            "%LOCALAPPDATA%\AnthropicClaude\claude.exe", _
            "%LOCALAPPDATA%\Programs\Claude\Claude.exe" _
        )
    Else
        Exit Function
    End If

    For Each p In candidates
        expanded = sh.ExpandEnvironmentStrings(p)
        If fso.FileExists(expanded) Then
            AutoDetectExe = expanded
            Exit Function
        End If
    Next
End Function

Function ParseProxyServer(raw)
    Dim parts, part, kv, k, v, res
    res = ""
    If InStr(raw, "=") > 0 Then
        parts = Split(raw, ";")
        For Each part In parts
            part = Trim(part)
            If InStr(part, "=") > 0 Then
                kv = Split(part, "=", 2)
                k = LCase(Trim(kv(0)))
                v = Trim(kv(1))
                If k = "https" And Len(v) > 0 Then
                    res = v
                    Exit For
                ElseIf k = "http" And Len(v) > 0 And Len(res) = 0 Then
                    res = v
                End If
            End If
        Next
    Else
        res = raw
    End If

    If Len(res) > 0 Then
        If InStr(res, "://") = 0 Then
            res = "http://" & res
        End If
    End If
    ParseProxyServer = res
End Function
