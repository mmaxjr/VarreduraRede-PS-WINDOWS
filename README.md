# VarreduraRede-PS-WINDOWS
Faz Varredura na sua rede e identifica IPs

powershell -ExecutionPolicy Bypass -File "VarreduraRede(1).ps1"

SAIDA: 

PS C:\WINDOWS\system32> powershell -ExecutionPolicy Bypass -File "C:\Users\Marcos Max\Downloads\VarreduraRede(1).ps1"
==================== IDENTIFICANDO GATEWAY E REDE ====================
Gateway detectado: 192.168.30.1
Adaptador: Ethernet (Realtek PCIe GbE Family Controller)
IP local: 192.168.30.220 / 24
Faixa de rede: 192.168.30.0/24  (254 hosts a testar)

==================== ESCANEANDO REDE ====================

==================== IDENTIFICANDO HOSTS ATIVOS ====================
192.168.30.1         2 ms   00-21-9B-FC-73-BF   (sem PTR/reverso)              Gateway
192.168.30.2         2 ms   C4-0D-96-E3-B1-D0   (sem PTR/reverso)
192.168.30.10        2 ms   3C-2A-F4-13-89-54   IMP-TECNICA
192.168.30.20        3 ms   00-C0-B7-83-48-24   (sem PTR/reverso)
192.168.30.32        0 ms   70-69-79-A6-AA-AD   Notebook.local
192.168.30.34        1 ms   1C-69-7A-ED-ED-39   DESKTOP-H5S6TGR.local
192.168.30.35        2 ms   64-1C-67-DB-EB-8F   DESKTOP-DQRDLMM.local
192.168.30.37        2 ms   3C-8A-1F-01-14-13   (sem PTR/reverso)
192.168.30.40        1 ms   F0-BF-97-E8-86-DF   DESKTOP-42A17AT.local
192.168.30.41        3 ms   38-68-DD-8A-B2-2D   (sem PTR/reverso)
192.168.30.51        3 ms   08-9E-01-8E-72-79   DESKTOP-GSBS43U.local
192.168.30.54        1 ms   F4-DD-06-C6-52-54   (sem PTR/reverso)
192.168.30.60        1 ms   AC-1E-A9-2E-EF-80   (sem PTR/reverso)
192.168.30.71        7 ms   C8-9C-DC-49-87-00   licitacao-02.local
192.168.30.75       35 ms   08-02-05-07-DD-CD   (sem PTR/reverso)
192.168.30.80        2 ms   00-0C-29-60-64-46   DESKTOP-RHONLEN.local
192.168.30.89        4 ms   BC-BA-C2-88-16-D8   (sem PTR/reverso)
192.168.30.167       2 ms   00-0C-29-99-26-1E   (sem PTR/reverso)
192.168.30.198       3 ms   00-0C-29-0A-B0-A0   (sem PTR/reverso)
192.168.30.199       2 ms   74-56-3C-F1-E9-FE   DESKTOP-4FD2NUH.local
192.168.30.200       3 ms   00-C0-B7-9D-A1-04   (sem PTR/reverso)
192.168.30.201       1 ms   94-B2-71-72-25-00   (sem PTR/reverso)
192.168.30.202       1 ms   1C-69-7A-ED-ED-09   SYMA-DEV-005.local
192.168.30.210       1 ms   E8-39-35-9C-E0-A9   hp400estoque.local
192.168.30.211       1 ms   6C-C1-47-12-84-62   (sem PTR/reverso)
192.168.30.212       1 ms   6C-C1-47-19-A7-E4   (sem PTR/reverso)
192.168.30.220       0 ms                       Marcos-Max.home.arpa           Este computador
192.168.30.226       1 ms   D0-94-66-C7-48-EE   SYMA-LOHANGR.local
192.168.30.230       3 ms   00-0C-29-4B-50-76   (sem PTR/reverso)
192.168.30.231       2 ms   BC-BA-C2-88-18-80   (sem PTR/reverso)
192.168.30.232       2 ms   74-56-3C-F2-50-56   (sem PTR/reverso)
192.168.30.250       1 ms   3C-4A-92-EA-95-B8   (sem PTR/reverso)
192.168.30.253       1 ms   38-68-DD-8A-B2-28   (sem PTR/reverso)

==================== RESUMO ====================
Faixa escaneada: 192.168.30.0/24
Hosts testados: 254
Hosts ativos: 33
Tempo total: 126.6 segundos

Relatorio salvo em: C:\Users\Marcos Max\Desktop\Varredura_Rede_20260619_111311.html
Abrindo relatorio...

<img width="1313" height="563" alt="image" src="https://github.com/user-attachments/assets/edef1ef0-c6f5-44a3-8a1f-e784c0d29b37" />


