
# install for Windows


```ps1
[Net.ServicePointManager]::SecurityProtocol = 'Tls12'; $f = "$env:TEMP\install-gmm.ps1"; iwr 'https://raw.githubusercontent.com/DASKR515/C-minus-minus/main/gmm/script-install/windows/install-gmm.ps1' -OutFile $f -UseBasicParsing; if ($?) { powershell -NoProfile -ExecutionPolicy Bypass -File $f }
```
