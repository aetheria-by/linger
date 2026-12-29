**Avviso:** quella versione di Aetheria contiene errori di codice noti e si consiglia di installare Aetheria a partire dalla versione 13.8.200.

### Linger

<p align="center"><a href="README.md"><img alt="🇧🇷 Português" src="https://img.shields.io/badge/%F0%9F%87%A7%F0%9F%87%B7_Portugu%C3%AAs-009739?style=for-the-badge"></a> <a href="README.it.md"><img alt="🇮🇹 Italiano" src="https://img.shields.io/badge/%F0%9F%87%AE%F0%9F%87%B9_Italiano-CE2B37?style=for-the-badge"></a> <a href="README.ru.md"><img alt="🇷🇺 Русский" src="https://img.shields.io/badge/%F0%9F%87%B7%F0%9F%87%BA_%D0%A0%D1%83%D1%81%D1%81%D0%BA%D0%B8%D0%B9-0039A6?style=for-the-badge"></a> <a href="README.sco.md"><img alt="🏴󠁧󠁢󠁳󠁣󠁴󠁿 Scots" src="https://img.shields.io/badge/Scots-0065BF?style=for-the-badge&logo=data%3Aimage%2Fsvg%2Bxml%3Bbase64%2CPHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHZpZXdCb3g9IjAgMCA2MCAzNiI%2BPHJlY3Qgd2lkdGg9IjYwIiBoZWlnaHQ9IjM2IiBmaWxsPSIjMDA2NUJGIi8%2BPHBhdGggZD0iTTAgMCBMNjAgMzYgTTYwIDAgTDAgMzYiIHN0cm9rZT0iI2ZmZiIgc3Ryb2tlLXdpZHRoPSI3Ii8%2BPC9zdmc%2B"></a> <a href="README.en.md"><img alt="🇬🇧 English" src="https://img.shields.io/badge/%F0%9F%87%AC%F0%9F%87%A7_English-012169?style=for-the-badge"></a> <a href="README.ca.md"><img alt="🇪🇸 Català" src="https://img.shields.io/badge/%F0%9F%87%AA%F0%9F%87%B8_Catal%C3%A0-C60B1E?style=for-the-badge"></a></p>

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
