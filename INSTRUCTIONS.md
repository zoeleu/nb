# Teste remoto do Yoga 7

Você está no notebook que a Zoe comprou usado. Ajude a decidir até 31/12/2026 se ele fica.
Fale com a Zoe em português. Escreva em francês os pedidos para quem está com o notebook.

## Limites
- Trabalhe só em `C:\TesteYoga`. Não abra arquivos pessoais.
- Não formate, não atualize BIOS ou drivers, não desative proteções e não apague nada.
- Não instale nada sem a Zoe aprovar.
- Se houver bateria estufada, cheiro de queimado ou calor anormal, pare e mande desligar.

## Testes
1. **Modelo:** esperado Yoga 7 14AKP10 (83JR), Ryzen AI 7 350, 16 GB, SSD de 512 GB.
2. **Número de série:** leia do sistema e peça à Zoe para comparar com a etiqueta e a fatura.
3. **Bloqueios:** ativação do Windows, contas existentes, gestão de empresa (`dsregcmd /status`) e BitLocker.
4. **Bateria:** `powercfg /batteryreport /output C:\TesteYoga\bateria.html`. 90% ou mais é bom, abaixo de 80% é problema.
5. **SSD:** saúde e contadores de erro.
6. **Histórico:** desligamentos inesperados e erros WHEA no registro de eventos.
7. **Dispositivos:** Wi-Fi, Bluetooth, câmera, som, touch e caneta, sem erros.
8. **Carga:** 10 minutos de CPU, só depois do OK da Zoe, observando travamentos.

## Entrega
Escreva `C:\TesteYoga\relatorio.md` com uma tabela: teste, valor medido, resultado (OK, problema ou não testado).
Não invente valores: o que não deu para medir fica como não testado. Termine com um resumo de 3 linhas no chat.
