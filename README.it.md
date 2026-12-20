### Linger

**Versione:** r15

- App vive nella RAM dopo essere state aperte
- Migrazione di ciò che è inattivo nella ZRAM sotto pressione
- ZRAM forzata a 3 GB
- Disegno cinque per tre
- Freezer delle app in cache disattivato
- Limite dei processi in background rimosso
- Phantom Process Killer disattivato e tetto alzato
- Bucket di standby portati ad attivo
- Eccezione nel Doze per le principali
- Batteria adattiva disattivata
- Standby delle app disattivato
- Ottimizzazione della batteria neutralizzata
- Limitatore di memoria neutralizzato
- Protezione nella coda di terminazione
- Compattazione delle app in cache attivata
- Tempo massimo del processo vuoto alzato
- Blocco contro la risincronizzazione di Google Play Services
- Pressione della cache dei file ridotta
- Protezione del working set in MGLRU
- Pool di processi precreati attivato
- Garbage collector che restituisce memoria senza uccidere
- Cache dell'indirizzo di risveglio di ogni app
- Scheduler di archiviazione diretto
- Lettura anticipata a 128
- Coda di archiviazione più grande
- Scrittura in background distanziata
- Pavimento di fluidità a 60 Hz
- Nessun calo a 30 Hz o meno
- Sostituzione della frequenza per app disattivata
- Percorso del frame accorciato
- Nessuna attesa di segnale né contropressione
- Tre buffer di frame
- Scale di animazione intatte
- Registro in linger.log
- Disinstallazione che ripristina il sistema

Dopo aver installato e riavviato, aspetta cinque minuti che il sistema si adatti prima di giudicare la fluidità.
