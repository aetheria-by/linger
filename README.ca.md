### Linger

**Versió:** r1.4.0


Mòdul per a KernelSU: manté les aplicacions a la RAM amb la pantalla apagada, obertura ràpida i fluïdesa a 60 Hz sense tallar notificacions ni aplicacions.

Què fa:

- Retenció d'aplicacions a la RAM amb la pantalla apagada (lmkd + processos en memòria cau), com a iOS.
- Obertura ràpida i fluïdesa a 60 Hz, sense tocar les escales d'animació.
- Estalvi de bateria amb la pantalla apagada, sense tancar notificacions ni aplicacions.
- Configuració central a `config.sh`, cada àrea darrere d'un flag.
- `uninstall.sh` restaura el sistema.

### Ús

1. Instal·leu el ZIP mitjançant KernelSU.
2. Reinicieu.
3. Per retenir aplicacions específiques, ompliu `RETAIN_PKGS` a `config.sh` amb els paquets, un per línia.

### Avís

No provat al dispositiu. Prova pendent: notificacions amb la pantalla apagada, obertura d'aplicacions, fluïdesa i bateria.
