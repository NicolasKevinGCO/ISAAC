# ISAAC - Intelligent System Analysis & Automated Control

Kit de diagnóstico, manutenção preventiva e automação em PowerShell para padronizar e acelerar atendimentos de suporte técnico em ambientes Windows 10 e Windows 11.

O projeto combina uma interface gráfica nativa em WPF (XAML), um motor de diagnóstico desacoplado sem dependências externas e rotinas automatizadas com geração de relatórios técnicos.

---

## Visão Geral

O **ISAAC** foi projetado para responder rapidamente à pergunta central de qualquer atendimento técnico:

> "O que está acontecendo com esta máquina e o que precisa ser corrigido?"

A partir de uma única interface, o técnico consegue executar uma varredura completa em 1 clique, rodar checklists automatizados de manutenção, aplicar correções diretas no sistema e exportar relatórios estruturados para anexar em chamados.

---

## Principais Funcionalidades

### 1. Diagnóstico Completo (1-Clique) e Health Score
* Coleta centralizada de Hardware, Sistema, Firmware, CPU, RAM, Armazenamento, Rede, Drivers, Serviços e Inicialização.
* Cálculo automático do **System Health Index (0 a 100)** com classificação (`HEALTHY`, `ATTENTION`, `CRITICAL`).
* Lista consolidada de achados (`OK`, `ATENCAO`, `CRITICO`) acompanhada de ações recomendadas para cada problema detectado.

### 2. Checklist e Rotina Automatizada
* Execução sequencial não-bloqueante de etapas selecionadas pelo técnico.
* Presets prontos para diferentes cenários de atendimento:
  * **Triagem Rápida**: Sistema, RAM, Disco e Rede.
  * **Auditoria Completa**: todos os módulos de diagnóstico, `DISM /CheckHealth` e exportação automática de relatórios.
  * **Preventiva + Reparo**: diagnóstico completo, inicialização automática de serviços críticos parados, limpeza de temporários, `DISM /CheckHealth`, `SFC /scannow` e exportação automática.

### 3. Módulos Interativos de Análise e Ação
* **Hardware e RAM**: identificação do equipamento, placa-mãe, BIOS/UEFI, modo de boot, Secure Boot, TPM, uptime, bateria, módulos físicos de memória, eventos `Memory`/`WHEA` dos últimos 7 dias e atalho para o Diagnóstico de Memória do Windows (`mdsched.exe`).
* **Disco e Limpeza**: análise de unidades lógicas, saúde física dos discos (`Get-PhysicalDisk`), cálculo de espaço em temporários (`%TEMP%` e `Windows\Temp`) e Lixeira (`C:\$Recycle.Bin`), limpeza automatizada e `CHKDSK /scan`.
* **Rede e Conectividade**: adaptadores ativos, teste de Gateway, latência e perda de pacotes para Internet (`1.1.1.1` e `8.8.8.8`), resolução DNS (`google.com` e `cloudflare.com`), cálculo de Jitter, Traceroute opcional, teste HTTPS e botões para `Flush DNS` e `Renovar IP`.
* **Processos e Inicialização**: listagem de processos ativos com filtro em tempo real, ordenação por Top CPU (delta) ou Top RAM, encerramento de processo por seleção e inspeção dos itens de inicialização (Registro `Run` e pastas `Startup`).
* **Serviços e Drivers**: monitoramento dos serviços críticos do Windows (`wuauserv`, `bits`, `Dnscache`, `Dhcp`, `Spooler`, `WinDefend`, `LanmanWorkstation`, `LanmanServer`), detecção de serviços automáticos parados, controle direto (Iniciar/Parar/Reiniciar/Corrigir Críticos), identificação de dispositivos com erro (`ConfigManagerErrorCode != 0`) e listagem de drivers assinados.
* **Reparo do Windows e Conta de Suporte**: execução com saída em tempo real para `SFC /scannow`, `DISM` (`CheckHealth`, `ScanHealth`, `RestoreHealth`), `CHKDSK`, reset dos serviços do Windows Update, rotina completa (`SFC + DISM + SFC`), provisionamento configurável de conta local de suporte e acesso aos scripts CLI originais.

### 4. Exportação de Relatórios e Inventário
* **HTML**: relatório visual responsivo pronto para visualização ou impressão/PDF.
* **TXT**: resumo técnico enxuto para colar em chamados ou registros de atendimento.
* **JSON**: estrutura completa de dados para futuras integrações com APIs, sistemas de chamados ou dashboards centrais.
* **Inventário**: geração do arquivo `identificacao-<HOST>.txt` na pasta `Reports` e em `C:\`.

---

## Arquitetura do Projeto

A aplicação adota separação em três camadas sobre PowerShell 5.1+ e .NET Framework (WPF), permitindo escalabilidade sem exigir instalação de runtimes adicionais nas máquinas atendidas:

```text
ISAAC IT/
├── Start-ISAAC-GUI.bat          # Launcher principal da interface gráfica (eleva para Administrador)
├── Start-Diagnosis.bat          # Launcher legado em console
├── GUI/
│   ├── MainWindow.xaml          # Layout WPF desacoplado
│   └── Isaac-GUI.ps1            # Controlador da UI, Runspaces assíncronos e bindings
├── Core/
│   ├── Engine/
│   │   ├── IsaacEngine.ps1      # Motor puro de coleta, diagnóstico, reparos e automação
│   │   └── IsaacReports.ps1     # Gerador de relatórios (HTML, JSON, TXT e Inventário)
│   ├── Diagnosis.ps1            # Módulo console legado - Diagnóstico Geral
│   ├── Diagnosis-Launcher.ps1   # Menu console legado
│   ├── Diagnosis-RAM.ps1
│   ├── Diagnosis-Disk.ps1
│   ├── Diagnosis-Rede.ps1
│   ├── Diagnosis-Windows.ps1
│   ├── Diagnosis-Drivers.ps1
│   ├── Diagnosis-Servicos.ps1
│   ├── Diagnosis-Startup.ps1
│   ├── Diagnosis-Processos.ps1
│   ├── Diagnosis-Suporte.ps1
│   └── Inventory-Log.ps1
└── Reports/                     # Diretório criado automaticamente para saída dos relatórios
```

### Escalabilidade
* **Motor desacoplado**: todas as funções em `Core/Engine/IsaacEngine.ps1` retornam objetos estruturados sem dependência de console (`Read-Host`/`Write-Host`), facilitando a adição de novos módulos, testes automatizados ou futura exposição via API/C#.
* **Execução assíncrona**: tarefas pesadas rodam em `Runspace` separado com sincronização via fila e `DispatcherTimer`, mantendo a interface responsiva durante scans e reparos.

---

## Requisitos

* Windows 10 ou Windows 11
* PowerShell 5.1 ou superior (nativo do Windows)
* .NET Framework com suporte a WPF (nativo do Windows 10/11)
* Privilégios de Administrador (recomendado para operações de `SFC`, `DISM`, `CHKDSK`, gerenciamento de serviços, encerramento de processos elevados e provisionamento de conta local)

---

## Como Executar

### Interface Gráfica (Recomendado)
Execute o arquivo abaixo (ele solicita elevação UAC automaticamente):

```bat
"ISAAC IT\Start-ISAAC-GUI.bat"
```

Ou diretamente via PowerShell em modo STA:

```powershell
powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -File ".\ISAAC IT\GUI\Isaac-GUI.ps1"
```

### Modo Console (Legado)
Execute `Start-Diagnosis.bat` ou qualquer módulo específico dentro de `ISAAC IT\Core\`:

```bat
"ISAAC IT\Start-Diagnosis.bat"
```

---

## Sistema de Classificação

| Status | Significado |
| :--- | :--- |
| `OK` | Parâmetro dentro do esperado |
| `ATENCAO` | Condição que merece análise ou manutenção preventiva |
| `CRITICO` | Falha ou risco imediato identificado |
| `INFO` | Informação técnica complementar |

O **Health Score** varia de `0` a `100` com base nos achados das categorias avaliadas:
* **HEALTHY**: pontuação >= 85 e nenhum item crítico.
* **ATTENTION**: pontuação >= 60 e nenhum item crítico.
* **CRITICAL**: pontuação < 60 ou presença de ao menos um item crítico.

---

## Observações

* O ISAAC é uma ferramenta de apoio ao troubleshooting. A disponibilidade de algumas métricas (como saúde física de disco, TPM, Secure Boot ou bateria) depende do fabricante, firmware e hardware do equipamento analisado.
* Ações destrutivas ou demoradas (encerramento de processos, limpeza de arquivos temporários, esvaziamento da Lixeira, `SFC`/`DISM` e criação de usuário local) solicitam confirmação explícita na interface antes da execução.

---

## Autor e Licença

Desenvolvido por **Nicolas Oliveira** para uso prático em rotinas de suporte técnico e infraestrutura de TI.

Projeto destinado a fins educacionais, experimentais e profissionais na área de suporte e administração de sistemas Windows.