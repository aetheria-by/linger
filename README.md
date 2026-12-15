### Linger

**Versão:** r1.4.0

Módulo para KernelSU: mantém os apps na RAM com a tela desligada, abertura rápida e fluidez a 60 Hz sem cortar notificações nem apps.

O que faz:

- Retenção de apps em RAM com a tela desligada (lmkd + processos em cache), como no iOS.
- Abertura rápida e fluidez a 60 Hz, sem mexer nas escalas de animação.
- Economia de bateria com a tela desligada, sem matar notificações nem apps.
- Configuração central em `config.sh`, cada frente atrás de uma flag.
- `uninstall.sh` repõe o sistema.

### Uso

1. Instale o ZIP pelo KernelSU.
2. Reinicie.
3. Para reter apps específicos, preencha `RETAIN_PKGS` em `config.sh` com os pacotes, um por linha.

### Aviso

Não testado no aparelho. Teste pendente: notificações com a tela desligada, abertura de apps, fluidez e bateria.
