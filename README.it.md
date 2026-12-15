### Linger

**Versione:** r1.4.0


Modulo per KernelSU: mantiene le app nella RAM con lo schermo spento, avvio rapido e fluidità a 60 Hz senza interrompere notifiche né app.

Che cosa fa:

- Mantiene le app nella RAM con lo schermo spento (lmkd + processi in cache), come su iOS.
- Avvio rapido e fluidità a 60 Hz, senza modificare le scale di animazione.
- Risparmio della batteria con lo schermo spento, senza chiudere notifiche né app.
- Configurazione centralizzata in `config.sh`, con ogni area dietro un flag.
- `uninstall.sh` ripristina il sistema.

### Uso

1. Installa lo ZIP tramite KernelSU.
2. Riavvia.
3. Per mantenere app specifiche, compila `RETAIN_PKGS` in `config.sh` con i pacchetti, uno per riga.

### Avviso

Non testato sul dispositivo. Test in attesa: notifiche con lo schermo spento, avvio delle app, fluidità e batteria.
