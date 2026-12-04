# 1D_Brenta: contesto del progetto

Modello idraulico 1D semi-implicito in Julia per la propagazione delle piene nel fiume Brenta,
sviluppato per una tesi di laurea magistrale (UNITN). Il codice, i commenti, i nomi e le risposte
sono in **italiano**. Repository: `github.com/nicolinimatteobs/1D_Brenta`, si lavora su `main`
o su branch personali che poi vengono uniti.

## Regole di lavoro

- **Non modificare il codice del modello senza il consenso dell'utente.** Prima di un cambiamento
  non banale spiega cosa vuoi fare e perché, poi aspetta l'ok. Per prove ed esperimenti usa
  **copie temporanee** del progetto (cartella di lavoro fuori dal repository), non i file in `Source/`.
- **Non far partire simulazioni del progetto senza un comando esplicito.** Le prove in copie
  temporanee vanno bene.
- **Commit e merge li fa l'utente**, a meno che non lo chieda espressamente.
- Se compare un NaN il modello si ferma da solo (`CHECK_NAN`): riportare fase, passo, tempo e posizioni.
- Nel repository i file sono salvati con fine riga **LF** (su Windows possono comparire CRLF nella
  copia locale): mantieni quello che trovi nel file.
- **`CLAUDE.md` descrive lo stato committato del progetto** e va aggiornato insieme a ogni commit che
  cambia codice, input, configurazione o risultati. Il lavoro in corso non committato non va descritto.
  In fondo, "Ultimo commit descritto" indica fino a dove arriva la descrizione: per aggiornarla si
  parte da `git log <quel commit>..HEAD`.
- Per i grafici si usa `Plots.jl`, con testi in italiano e unità di misura.

## Come si usa

```bash
julia --project=. -e "using Pkg; Pkg.instantiate()"     # la prima volta
julia --project=. -O2 main.jl                          # condizioni iniziali + simulazione
julia --project=. strumenti/controllo_input.jl         # controllo a secco degli input, nessuna simulazione
julia --project=. strumenti/grafici_simulazione.jl     # grafici in <output>/grafici
julia --project=. strumenti/grafici_spinup.jl          # figura e animazione del riempimento in <output>/grafici
julia --project=. strumenti/confronto_reference.jl     # confronto con il 2D in reference/
```

La taratura dello scambio laterale con la piana (soglia, T, ritardo) ha i suoi script in
`calibrazione_scambio/`, descritti in `calibrazione_scambio/leggimi.md` (vedi "Scambio laterale con la piana").

Tutti i comandi vanno lanciati dalla cartella del progetto: i percorsi in `settings.txt` sono relativi.
Gli script dei grafici accettano argomenti facoltativi, per lavorare su una cartella diversa da quella
della riga 5 di `settings.txt` senza modificarlo:

```bash
julia --project=. strumenti/grafici_simulazione.jl output/S_50m/fittizio_1 input/idrogrammi/fittizio_1/piena.csv
julia --project=. strumenti/grafici_spinup.jl      output/S_50m/fittizio_1
julia --project=. strumenti/confronto_reference.jl output/S_50m/fittizio_1 reference/ns_50_fittizio_1_discharge.csv
julia --project=. strumenti/animazioni_2D.jl       output/S_50m/fittizio_1 reference/ns_50_fittizio_1_wse.csv reference/ns_50_fittizio_1_discharge.csv
julia --project=. strumenti/confronto_valle.jl     output/S_50m/fittizio_1 reference/ns_50_fittizio_1_wse.csv reference/ns_50_fittizio_1_discharge.csv
julia --project=. strumenti/confronto_valle.jl     output/S_50m/fittizio_1 reference/ns_50_fittizio_1_wse.csv reference/ns_50_fittizio_1_discharge.csv S1000 S2150 S4000 S6000
julia --project=. strumenti/confronto_valle.jl     output/S_50m/fittizio_1 reference/ns_50_fittizio_1_wse.csv reference/ns_50_fittizio_1_discharge.csv --nome=13_1 S2400 S2800 S2900 S2950
julia --project=. strumenti/confronto_valle.jl     output/S_50m/fittizio_1 reference/ns_50_fittizio_1_wse.csv reference/ns_50_fittizio_1_discharge.csv --nome=13_2 S3650 S4400 S5200 S5750
julia --project=. strumenti/errore_tirante_sezioni.jl output/S_50m 0.01   # tutti gli scenari insieme (argomenti facoltativi)
julia --project=. strumenti/estrai_wse_2D.jl ../Test_Brenta/results/inputs/ns_50_fittizio_1_results.h5 reference/ns_50_fittizio_1_wse.csv
```

**Attenzione:** gli esempi qui sopra e la numerazione dei grafici qui sotto si riferiscono al Test_Brenta (6 km): le
cartelle `output/S_50m/` … e le geometrie `Test_Brenta/` sono state tolte dal repository in `fc728e7` (restano nella storia
di git), e i riferimenti 2D dei fittizi sono ora in `reference/fittizi_ns_50/`. Gli strumenti di `strumenti/` leggono
solo il canale principale e non sono ancora adattati al Brenta completo (ramo, riferimenti `reference/Brenta_completo/`).

**Grafici del Brenta completo** (`output/vaia/grafici/`, Vaia, canale principale): `piena_1D_2D.gif` (1D senza ponti e
2D), `piena_con_ponti_1D_2D.gif` (1D con i ponti e 2D), `piena_ponti_1D_2D.gif` (le due prove 1D e il 2D),
`piena_1D_con_senza_ponti.gif` e `1D_con_senza_ponti.png`/`.txt` (solo 1D, con − senza ponti). Ogni GIF ha un
fotogramma ogni 15 min con tirante, portata e differenza di livello lungo il Brenta, con i ponti segnati; il 2D (un'uscita
ogni ora) è interpolato negli istanti del 1D. Gli script che li fanno (`gif_vaia.jl`, `gif_1D_ponti.jl`,
`confronto_ponti.jl`) **non sono nel repository**: sono in `C:\Users\nicol\Desktop\prove_1D_Brenta_completo\ponti\`.

`estrai_wse_2D.jl` (due argomenti obbligatori) scrive i livelli 2D di riferimento dai risultati BASEMENT:
gruppo `RESULTS/NodeStrg/StateVar`, variabile 1 (la 2 è la portata), tempo dall'attributo `t` di ogni
uscita, colonne `WSE_S0050 [m]` … `WSE_S6000 [m]` associate per nome tramite `NodeStrg/StrNames` (le
nodestring BC e P17 sono saltate). Dagli `.h5` vecchi rigenera byte per byte i `wse.csv` vecchi.

Numerazione dei grafici in `<output>/grafici`:

| N. | File | Script |
|---|---|---|
| 1-6 | condizioni iniziali, idrogrammi, tiranti, profili, estrapolazione, mappe | `grafici_simulazione.jl` |
| 7-8 | `7_confronto_S6000.png`, `8_colmo_lungo_il_tratto.png` (e `confronto_S6000.txt`) | `confronto_reference.jl` |
| 9 | `9_piena_1D_2D.gif` | `animazioni_2D.jl` |
| 10-11 | `10_spinup_convergenza.png`, `11_spinup_animazione.gif` | `grafici_spinup.jl` |
| 12 | `12_confronto_valle_tirante_portata.png` (e `confronto_valle.txt`) | `confronto_valle.jl` |
| 13 | `13_confronto_sezioni_tirante_portata.png` (e `confronto_sezioni.txt`) | `confronto_valle.jl` con i nomi delle sezioni |
| 13_1, 13_2 | come il 13, sezioni scelte con il grafico 14 (e `confronto_sezioni_13_N.txt`) | `confronto_valle.jl --nome=13_N` |
| 14 | `14_errore_tirante_sezioni.png` (e `errore_tirante_sezioni.txt`), in `output/S_50m/grafici/` | `errore_tirante_sezioni.jl` |
| 15 | `15_conservazione_volume.png` (e `conservazione_volume.txt`) | `grafico_volumi.jl` |

`grafico_volumi.jl` (`julia --project=. strumenti/grafico_volumi.jl <cartella degli output>`) ricostruisce passo per passo,
come `BILANCIO_DI_MASSA`, i volumi entrati, usciti a valle, usciti verso la piana e rientrati (da `Q_lat.csv`) e il
volume in alveo (aree delle tabelle della riga 1): volumi cumulati, entrato = uscito a valle + rimasto nella piana +
aumento in alveo, errore nel tempo (sotto 0,02 m³, solo arrotondamenti dei file) e portate scambiate.
In `output/Volume_in_out/svuotamento_32h/fittizio_1` … `fittizio_4` (tabelle `S_50m_q2`, scambio `tabella` con i valori
tarati, rilascio lento in 32 h e serbatoio attivo) e in `output/Volume_in_out/svuotamento_24h/` (uguale, con il rilascio
lento in 24 h, riga 14) ci sono tutti i grafici 1-15, ciascuno nella sua cartella `grafici/` (il 14, comune ai quattro
scenari, è copiato in ognuna). Il confronto tra le due è in `output/Volume_in_out/confronto/`, fatto con
`strumenti/confronto_simulazioni_2D.jl` (`<cartella di uscita> <cartella 1> <etichetta 1> <cartella 2> <etichetta 2> ...`,
ogni cartella con `fittizio_1` … `fittizio_4`): portata e tirante nel tempo in S1000, S3500, S4200 e S6000 (grafici 1-2
per scenario), colmo e tirante massimo lungo il tratto (3), portata 1D − 2D in S6000 (4), indici in `confronto.txt`.
Le due versioni sono quasi uguali: con 24 h NSE medio in S6000 0,997 contro 0,998, scarto quadratico medio del tirante
3,6-4,0 cm contro 3,5-3,7, nella piana restano 12 000-13 000 m³ in meno (circa 95 000 invece di 108 000; 72 000 e 84 000 nel `fittizio_2`) e nel ramo calante finale il 1D sta
0,2-0,3 m³/s più in alto; anticipo della discesa in S6000 quasi uguale (4-21 min).
Legende: nei grafici 8, 12 e 13 stanno sopra i pannelli, nel 10 a destra, nella GIF 9 e nella 11 in alto a destra,
per non coprire le curve. `confronto_reference.jl`, se trova `Q_lat.csv`, prende da lì uscite e rientri del grafico 8
(le 4 uscite e i 4 rientri maggiori tra 2,5 e 4 km, elencati in un riquadro); per i risultati vecchi usa ancora la
formula dello sfioro. Le etichette "1D con sfioro" sono diventate "1D".

La GIF della piena del solo 1D (vecchio 7) e quella del solo 2D (vecchio 10) sono state tolte. Le cartelle
`output/tratto_brenta*`, `output/rettangolare` e `output/vaia` hanno ancora la numerazione vecchia. Il
grafico 13 e il terzo pannello del 12 ci sono solo in `output/S_50m/` (le altre cartelle hanno il 12 a
due pannelli).

`animazioni_2D.jl` (argomenti obbligatori) crea `9_piena_1D_2D.gif` (1D e 2D sovrapposti, con la
differenza di quota): il 1D è interpolato negli istanti del 2D (ogni 15 min) e le sezioni 2D ancora
asciutte non sono disegnate. Stampa media, scarto quadratico medio e massimo della differenza di quota,
ma il massimo cade di solito sul fronte 2D che arriva (prime 2,5 h) e non è significativo.

`confronto_valle.jl` (tre argomenti obbligatori, poi eventuali nomi di sezioni) confronta 1D e 2D:
- senza sezioni fa il grafico 12 nell'ultima sezione: tirante e portata nel tempo, più il tirante in
  funzione della portata con la scala di deflusso degli scalini 2D (da `calcolo_tabelle_daBM/input/S_0050_6000/`);
- con i nomi di una o più sezioni fa il grafico 13: una riga per sezione, tirante e portata nel tempo
  affiancati (in `output/S_50m` S1000, S2150, S4000 e S6000, cioè 8 pannelli). Con `--nome=13_1` grafico
  e testo prendono quel numero (`13_1_confronto_sezioni_tirante_portata.png`, `confronto_sezioni_13_1.txt`)
  e il 13 non viene sovrascritto: in `output/S_50m` il 13_1 ha S2400, S2800, S2900 e S2950, il 13_2
  S3650, S4400, S5200 e S5750. Erano le peggiori e le migliori del grafico 14 con le tabelle e i
  riferimenti vecchi: oggi delle peggiori resta solo S2400 (vedi "Errore del tirante a parità di portata").
- Il tirante 2D è il livello 2D meno il talweg della geometria 1D; gli istanti 2D asciutti sono esclusi.
- **Attenzione:** la scala di deflusso degli scalini 2D è letta da `calcolo_tabelle_daBM/input/S_0050_6000_q2` (o `_q5`),
  che da `9a39823` non è più nel repository. Lo script non si ferma (`isfile`), ma senza quei file mancano la scala
  degli scalini nel grafico 12 e lo scarto a parità di portata nei file di testo.
- Nei file di testo c'è anche lo scarto **a parità di portata**: tirante meno quello degli scalini 2D
  alla stessa portata, per il 1D e per il 2D. È il confronto giusto per i livelli (vedi "Livelli 1D e 2D
  a parità di portata"): allo stesso istante pesano anche lo sfasamento e la portata diversa.

`errore_tirante_sezioni.jl` (argomenti facoltativi: cartella con gli scenari, predefinita `output/S_50m`,
e soglia relativa, predefinita 0,01) fa il grafico 14 per tutti gli scenari `fittizio_*` della cartella
insieme, con i riferimenti `reference/ns_50_<scenario>_*.csv`. Per ogni sezione prende gli istanti 2D bagnati in
cui `|Q1D − Q2D| ≤ soglia·Q2D` e calcola lo scarto quadratico medio del tirante 1D − 2D (2D come
riferimento): una linea per scenario, sezioni sulle x, nomi delle 6 sezioni peggiori (sopra) e delle 6
migliori (sotto, con un triangolo verde). In `errore_tirante_sezioni.txt` ci sono le 15 peggiori e le 15
migliori e, sezione per sezione, anche la differenza media (il segno), il numero di istanti e le portate
selezionate. Vedi "Errore del tirante a parità di portata, sezione per sezione".

`confronto_reference.jl` confronta solo il periodo comune tra simulazione e riferimento e, sezione per
sezione, scarta gli istanti in cui il riferimento ha portata nulla (2D che parte da alveo asciutto).
Se il riferimento non ha ancora raggiunto il colmo quando finisce, il colmo non viene confrontato.
Le colonne del riferimento sono associate alle sezioni arrotondando l'ascissa ai 50 m (con le sezioni
a 200 m dà le stesse colonne di prima).
Nel grafico 8 (pannello del colmo) segna con un rombo e con il nome le sezioni del 1D che sfiorano in un
tratto, predefinito **tra 2,5 e 4,0 km** (terzo e quarto argomento facoltativi, in km), con l'argine e
il volume uscito. Lo sfioro è ricavato da `eta.csv` con la formula del modello; il totale e le sezioni
sono anche nelle ultime due righe di `confronto_S6000.txt`. Con una geometria a 4 colonne non segna niente.
Tutti gli strumenti leggono tabelle e geometria dalle righe 1-2 di `settings.txt`: devono essere quelle
della simulazione che si sta analizzando.
Una simulazione del Test_Brenta richiede pochi secondi: circa 15 s con 30 sezioni, compresa la
compilazione; con 120 sezioni (50 m) 2-3 s di calcolo per 24-39 h simulate.

## Struttura

| Percorso | Contenuto |
|---|---|
| `main.jl` | Avvia `RUN_SIMULATION.SEMI_IMPLICIT_BRENTA_2D_1D!()` |
| `Resoconto_modello_1D.md` | Spiegazione di tutto il codice come flusso di lavoro, con i pezzi di codice (per chi lo vede la prima volta) |
| `approfondimenti/` | 21 PDF di approfondimento collegati dal resoconto (teoria, equazioni, flowchart, codice senza commenti, esempi con dati sintetici), uno per passo o funzione, **generali**: niente risultati delle prove sul Test_Brenta, per chi prende il codice dal repository; si rigenerano con `python approfondimenti/genera/genera.py [numeri]` (Python con `reportlab` e `matplotlib`; gli estratti di codice sono presi dai sorgenti, quindi vanno rigenerati quando il codice cambia; il PDF 21 prende gli estratti da `calcolo_tabelle_daBM/src/main.jl`, che non è più nel repository, quindi oggi non si può rigenerare) |
| `Source/Run_Simulation.jl` | Modulo che include gli altri file |
| `Source/Semi_Implicit_Brenta_2D_1D.jl` | Il solutore: riempimento (condizioni iniziali) e simulazione |
| `Source/subroutines.jl` | Lettura tabelle e geometria, `READ_VALUES`, `UNIFORM_LEVEL`, idrogrammi, Thomas, `CHECK_NAN` |
| `Source/module.jl` | `INITIAL_SETTINGS!` (lettura di `settings.txt`), `FILE_SIZE`, `ALLOCATE_ARRAYS!`, `LOAD_DATA!` |
| `Source/struct.jl` | `struct Parametri` |
| `Source/writing.jl` | `INIT_OUTPUT` (file aperti per tutta la simulazione), `WRITE_OUTPUT!`, `CLOSE_OUTPUT!`, `BILANCIO_DI_MASSA` |
| `Source/ponti.jl` | Ponti come condizioni al contorno interne: `READ_BRIDGES`, `READ_HQ`, `Q_HQ` (vedi "Ponti") |
| `settings.txt` | Configurazione della simulazione (vedi sotto) |
| `input/geometria/Brenta/<caso>/` | Tabelle delle sezioni, geometria e `topologia_sezioni.csv` del Brenta completo (738 sezioni: 677 del Brenta e 61 del Brenta Vecchio): `Brenta_completo_40_20h_EN/` (quella in uso, Ks = 30 costante), `Brenta_completo_40/` (40 scalini, Ks equivalente dal 2D) e `Brenta_completo_40_20h_EN_Fr/` (tabelle `lenta` e `veloce` a 16 colonne, con Fr: il codice non le legge). Vedi "Brenta completo". Le geometrie del Test_Brenta (`Test_Brenta/S_50m` ecc.) e le altre del Brenta (`_20`, `_40_EN`, `Brenta_caldonazzo_borgo`) sono state tolte in `fc728e7` |
| `input/idrogrammi/<evento>/` | Tutti gli idrogrammi di un evento (`t [s], Q [m3/s]`): monte, affluenti e il loro elenco `affluenti.csv` (vedi "Idrogrammi di un evento" in "Formato degli input") |
| `input/ponti/` | File dei ponti (riga 18 di `settings.txt`): `ponti_brenta_completo.csv` (vedi "Ponti") |
| `input/rami/` | File del ramo secondario (riga 16 di `settings.txt`): `brenta_vecchio.csv` (vedi "Ramo secondario") |
| `input/hq_relations/` | Scale di deflusso dei manufatti, `quota [m s.l.m.], portata [m³/s]` senza intestazione (vedi "Scale di deflusso dei manufatti"). Le sei `hq_*` sono usate dai ponti (vedi "Ponti"); `IN_PT_BORD.txt` e `SIFONE.txt` no. C'è anche `qq_diversione.csv`, la curva portata-portata della diversione del Brenta Vecchio (colonna 2 portata del Brenta a monte, colonna 3 portata del ramo), usata dal ramo secondario |
| `output/vaia/` | Unico risultato nel repository: Vaia sul Brenta completo, senza ponti (principale e `ramo/`), con i grafici in `grafici/` (vedi "Brenta completo"). Le cartelle del Test_Brenta (`output/S_50m/`, `Volume_in_out/` …) sono state tolte in `fc728e7` |
| `reference/` | Risultati del modello 2D usati come riferimento. `Brenta_completo/`: portate e livelli (`<evento>_discharge.csv`, `<evento>_wse.csv`, colonne `Q_B00000 [m3/s]` … e `WSE_B00000 [m]` …, più le nodestring dei ponti e dei controlli, un'uscita ogni ora) per `Vaia`, `Vaia_IC`, `novembre_sim`, `aprile_sim`, `gennaio_sim` e `scalini`. `fittizi_ns_50/`: i riferimenti dei fittizi del Test_Brenta (`ns_50_fittizio_N_*`, `ns_50_scalini_*`). `Brenta_caldonazzo_borgo_*.csv`: riferimenti della geometria fino a Borgo (tolta) |
| `analisi_livello_Borgo.pdf` | Analisi del livello a Borgo (aggiunta in `79a1e89`) |
| ~~`calcolo_tabelle_daBM/`~~ | **Non è più nel repository** (da `9a39823`): la costruzione delle tabelle 1D dai risultati 2D è diventata un processo indipendente, fuori da questa cartella. Le tabelle già costruite restano in `input/geometria/` (vedi "Costruzione delle tabelle") |
| `calibrazione_scambio/` | Taratura del serbatoio della piana per lo scambio `tabella`: script, `risultati/taratura.csv`, riepiloghi e grafici, `leggimi.md`; le uscite delle simulazioni (`out/`) non sono nel repository |
| `strumenti/` | Script di controllo, grafici e confronto |
| `idromaker/main.jl` | Crea gli idrogrammi degli scenari fittizi in `input/idrogrammi/fittizio_*/piena.csv` (`Centa.csv` è solo un termine di paragone) |

## settings.txt

Letto **per posizione** (18 righe, non spostarle; dopo ci sono la legenda e vecchie configurazioni; le righe 16 e 18
vuote valgono `nessuno` e la 17 vuota 900, quindi i file a 15-17 righe restano validi):

| Riga | Contenuto |
|---|---|
| 1 | Tabelle delle sezioni (es. `input/geometria/Brenta/Brenta_completo_40_20h_EN/tabella_sezioni.csv`) |
| 2 | Geometria (es. `input/geometria/Brenta/Brenta_completo_40_20h_EN/localslope_xcoord.csv`; accanto deve esserci `topologia_sezioni.csv` se si usano ramo o ponti) |
| 3 | Idrogramma in ingresso da monte |
| 4 | File degli affluenti (es. `input/idrogrammi/vaia/affluenti.csv`) o `nessuno`; letto solo se la riga 9 è `si` (vedi "Affluenti") |
| 5 | Cartella degli output (creata se non esiste) |
| 6 | Tempo iniziale |
| 7 | Passo temporale massimo [s] |
| 8 | Numero massimo di passi |
| 9 | Affluenti attivi: `si` o `no` (accetta anche `sì`, `true`/`false`, `1`/`0`) |
| 10 | Scambio laterale con la piana: `sfioro` (sfioro libero sugli argini), `tabella` (colonna ΔQ delle tabelle e serbatoio della piana; servono tabelle a 14 colonne, es. `S_50m_q2`) o `nessuno` |
| 11 | Serbatoio della piana (solo con `tabella`): soglia [m³] |
| 12 | Serbatoio della piana: tempo di svuotamento T [h] (0 = tutto subito) |
| 13 | Serbatoio della piana: ritardo τ [h] |
| 14 | Serbatoio della piana: rilascio lento della parte sotto la soglia [h] (0 = resta nella piana) |
| 15 | Serbatoio attivo: `si` o `no` (la parte oltre la soglia rientra anche quando la tabella non chiede rientri) |
| 16 | File del ramo secondario (es. `input/rami/brenta_vecchio.csv`) o `nessuno` (vedi "Ramo secondario") |
| 17 | Intervallo di salvataggio degli output [s] (vuota = 900): una riga ogni intervallo, più lo stato iniziale e l'ultimo; il passo viene accorciato per arrivare esattamente agli istanti di salvataggio |
| 18 | File dei ponti (es. `input/ponti/ponti_brenta_completo.csv`) o `nessuno` (vedi "Ponti") |

- Fino a `d8966ad` le righe erano 33: 3-13 e 15-21 gli idrogrammi dei 18 affluenti con nomi fissi nel codice, 14 il
  monte, 22 l'output, 23 il Ks (non più usato, tolto), 24-33 come le attuali 6-15. Le simulazioni e le descrizioni più
  sotto che citano quei numeri di riga si riferiscono al formato vecchio.
- Numero di righe e colonne delle tabelle, numero di sezioni e numero di affluenti **sono ricavati dai file**
  (`FILE_SIZE`, `READ_TRIBUTARIES`): non serve più il vecchio `struttura_output.txt`.
- L'idrogramma di monte deve esistere; quelli degli affluenti solo se gli affluenti sono attivi.
- La durata simulata è il tempo finale **più breve** tra gli idrogrammi letti.
- Il `settings.txt` committato è la configurazione di lavoro sul **Brenta completo**: tabelle
  `input/geometria/Brenta/Brenta_completo_40_20h_EN/` (Ks = 30), piena di Vaia (`input/idrogrammi/vaia/Caldonazzo.csv`)
  con i 18 affluenti di `vaia/affluenti_completo.csv` accesi, output in `output/vaia`, dt massimo 60 s, scambio
  `nessuno` (righe 11-15 lasciate a 150000, 0.5, 1, 24, `si`), ramo secondario attivo (`input/rami/brenta_vecchio.csv`),
  output ogni 900 s, **ponti attivi** (`input/ponti/ponti_brenta_completo.csv`). I risultati in `output/vaia` sono stati
  fatti prima dei ponti (riga 18 assente, cioè `nessuno`): con questo `settings.txt` un nuovo run li sovrascriverebbe
  con quelli con i ponti.
- La configurazione sul Test_Brenta (file tolti in `fc728e7`) era: geometria `Test_Brenta/S_50m_q2/`, affluenti spenti, scambio
  `tabella` (150000, 0.5, 1, 24, `si`), idrogramma `fittizio_4`, output `output/Volume_in_out/svuotamento_24h/fittizio_4`
  (righe 1-5 e 9-10 da rimettere, riga 16 `nessuno`). Il valore tarato del rilascio lento resta 32 h
  (`svuotamento_32h`, di poco migliore: vedi "Scambio laterale con la piana"). I risultati in
  `output/Volume_in_out/svuotamento_32h/` e `svuotamento_24h/` sono fatti con quella configurazione e con W nel Newton
  (righe 3, 5 e 14 a parte; nel formato a 33 righe, che dà gli stessi risultati byte per byte).
  I risultati in `output/S_50m/fittizio_N` sono invece con la geometria `S_50m` e lo scambio `sfioro`
  (righe 1-2 su `S_50m`, riga 10 `sfioro`), fatti in una copia temporanea. Per gli
  altri fittizi cambiare righe 3 e 5. Prima di lanciare controllare sempre righe 1-5 e 9:
  gli strumenti leggono tabelle e geometria dalle righe 1-2.

## Formato degli input

**Tabelle delle sezioni** (CSV con intestazione, 12 colonne, righe raggruppate per sezione e con
quote crescenti): `sezione, WSE, Ω, Ω_s, β, β_s, jden, jden_s, W, W_s, RH, RH_s`.
- La colonna 2 è la **quota del pelo libero** (non il tirante). Il passo tra le quote può essere non costante.
- Le colonne `_s` sono le pendenze rispetto alla quota, usate per l'interpolazione lineare.
- `jden = Ks²·RH^(4/3)/g` è il denominatore del termine d'attrito (γ = |u|/jden). La scabrezza usata
  in moto vario è quindi **quella contenuta nelle tabelle**: in quelle da `calcolo_tabelle_daBM` è
  il Ks equivalente ricavato dal 2D, livello per livello. Anche lo stato iniziale e la condizione di
  uscita usano l'attrito delle tabelle (`UNIFORM_DISCHARGE`, `Q = A·√(g·jden·S)`).
- **Ultima sezione:** il suo `jden` non descrive l'attrito ma la condizione di uscita. In
  `calcolo_tabelle_daBM` il Ks è ricavato con la pendenza che il modello usa all'uscita (la `local_slope`
  dell'ultima sezione, cioè la pendenza media del fondo), così `Q = A·√(g·jden·S)` riproduce la scala di
  deflusso degli scalini 2D (vedi "Condizione al contorno di valle").
- `β` è il coefficiente di quantità di moto: 1 nelle tabelle in uso, calcolato dal 2D in quelle di
  `S_50m_beta` (vedi "Costruzione delle tabelle").
- **Colonne 13-14 facoltative, `ΔQ, ΔQ_s`** (tabelle `S_50m_q2`): portata della sezione meno quella della
  sezione precedente negli scalini 2D, riga per riga, e la sua pendenza rispetto alla quota. Il modello le usa
  solo con lo scambio `tabella`; le tabelle a 12 colonne restano valide (ΔQ = 0).

**Geometria**: `section, local_slope, x_coord_[m], talweg_[m]`, una riga per sezione. La pendenza
locale è negativa verso valle (nel codice si usa `abs`). Dopo queste possono esserci
`argine_dx_[m], argine_sx_[m]`, quote assolute degli argini (in `calcolo_tabelle_daBM` vengono da
`bankpoints.csv` nella cartella di input del caso). I file a 4 colonne restano validi: gli argini valgono `Inf` e non c'è sfioro.

**Idrogrammi di un evento.** Regola: tutti gli idrogrammi di un evento stanno in una sola cartella,
`input/idrogrammi/<nome_evento>/`. Nella cartella ci sono:
- l'idrogramma della **condizione di monte**, per esempio `monte.csv`;
- un file per ogni **affluente**, per esempio `Ceggio.csv`, `Centa.csv`;
- il file degli affluenti **`affluenti.csv`**, che li elenca.

In `settings.txt` la riga 3 punta all'idrogramma di monte e la riga 4 a `affluenti.csv` della stessa cartella:

```
input/idrogrammi/<nome_evento>/monte.csv          (riga 3)
input/idrogrammi/<nome_evento>/affluenti.csv      (riga 4)
```

Formato degli idrogrammi (monte e affluenti):
- **due colonne**, tempo [s] e portata [m³/s], **senza intestazione**;
- separate da virgola, spazi o tabulazione; le righe vuote sono saltate;
- il primo tempo **deve essere 0** e il passo **costante** (per esempio 900 s): `LAGRANGE_INTERPOLATION!` sceglie i
  punti supponendo così (vedi l'approfondimento 05);
- tutti gli idrogrammi dell'evento devono durare almeno quanto la simulazione: la durata simulata è il tempo finale
  più breve tra quelli letti (monte e, se attivi, affluenti);
- la prima portata è quella dello stato iniziale e del riempimento.

```
0,5.07
900,5.07
1800,5.12
...
```

Struttura di `affluenti.csv`:
- CSV con la riga di intestazione **`nome,idrogramma,sezione`** (più, facoltativa, **`ritardo_[min]`**) e poi **una riga
  per affluente, da monte a valle**;
- `ritardo_[min]`: tempo con cui l'idrogramma arriva alla sezione (vuoto o assente = 0). In simulazione l'affluente al
  tempo t porta la portata dell'idrogramma al tempo t − ritardo (la prima portata finché non è arrivato:
  `DELAYED_INFLOW`); nel riempimento conta solo la prima portata. Con ritardo 0 i risultati sono quelli di prima;
- il numero di affluenti è il numero di righe: nessun limite e nessuna modifica al codice;
- `nome`: un nome qualunque, usato nei messaggi;
- `idrogramma`: percorso del file **relativo alla cartella del progetto** (come in `settings.txt`), quindi
  `input/idrogrammi/<nome_evento>/<file>.csv`;
- `sezione`: numero della sezione di sbocco, da 1 al numero di sezioni (la riga del file della geometria, colonna
  `section`). Se è vuota, l'affluente k dell'elenco va in `round(k*imax/(n_aff+1))`, cioè gli affluenti senza sezione
  sono distribuiti uniformemente lungo il tratto. La sezione dipende dalla geometria: cambiando la geometria
  (per esempio da 200 a 50 m) va riscritta;
- gli affluenti con picco ≥ 10 m³/s entrano sulla sezione indicata e sulle due vicine.

```
nome,idrogramma,sezione
Ceggio,input/idrogrammi/<nome_evento>/Ceggio.csv,25
Levico,input/idrogrammi/<nome_evento>/Levico.csv,
Centa,input/idrogrammi/<nome_evento>/Centa.csv,62
```

Controlli e casi particolari:
- Se l'evento non ha affluenti, si scrive `nessuno` nella riga 4, oppure `no` nella riga 9. Con `no` il file non
  viene letto, quindi può anche mancare.
- `READ_TRIBUTARIES` controlla il file all'avvio: file mancante, idrogramma mancante, sezione fuori dal tratto o non
  numerica, numero di colonne diverso da 3 fermano il programma con il numero di riga.
- Prima di lanciare, `julia --project=. strumenti/controllo_input.jl` stampa gli affluenti letti, con la loro sezione o
  "auto", e la durata simulata.

Le cartelle di oggi seguono la regola solo in parte:
- `input/idrogrammi/vaia/` è completa: il monte è `Caldonazzo.csv`, ci sono i 18 affluenti e `affluenti.csv`, tutti
  senza sezione (`IC_Vaia.txt` è un vecchio file non usato);
- `fittizio_1` … `fittizio_4` e `prova_tratto_brenta` hanno solo l'idrogramma di monte (`piena.csv`), perché sono stati
  usati sempre con gli affluenti spenti. Per usarli con degli affluenti vanno aggiunti nella cartella, con il loro
  `affluenti.csv`.
- `vaia`, `piena_novembre`, `piena_aprile` e `piena_gennaio` hanno `affluenti_completo.csv` per le geometrie
  `Brenta/Brenta_completo_*` (stessa numerazione delle sezioni): i 18 affluenti fino alla fine del dominio, con
  sezioni e ritardi presi dall'elenco di `Resoconto_modello_1D.md` (§8, "Note sull'ingresso degli affluenti"):
  Centa B01950 (40), Levico B02300 (47), Brenta1 B03600 (73), Brenta2 B07600 (153), Brenta3 B11750 (236),
  BrentaNuovo B15050 (302), BrentaVecchio2 B15150 (304, 20 min), BrentaVecchio3 B15150 (304, 5 min),
  Moggio B17800 (357, 5 min), Ceggio B17950 (360, 4 min), Maso B21150 (424, 15 min), Chieppena B21500 (431, 5 min),
  Brenta4 B23050 (462), Brenta5 B26950 (540), Brenta6 B30400 (609, 10 min), Grigno B32400 (649), e nel ramo
  BrentaVecchio1 V00350 (685) e BrentaVecchio4 V02750 (733). `vaia/affluenti_caldonazzo_borgo.csv` è l'analogo per la
  geometria `Brenta/Brenta_caldonazzo_borgo` (fino a Borgo, numerazione diversa nel ramo).

**Output** (separati da spazi, una riga per passo temporale):
- `Q.csv`: portate alle **interfacce** (imax+1 valori: l'ultimo è l'uscita);
- `eta.csv`, `h.csv`: quota del pelo libero e tirante nelle **sezioni** (imax valori);
- `time.csv`: tempo [s];
- `Q_lat.csv`: scambio laterale con la piana in ogni sezione [m³/s], positivo se l'acqua entra, negativo se esce
  (imax valori; con lo sfioro è l'uscita cambiata di segno);
- `IC_*`: gli stessi file per la fase di riempimento;
- `bilancio.txt`: **controllo del bilancio di massa** della simulazione (dopo il riempimento), scritto e stampato
  a fine run da `BILANCIO_DI_MASSA` (`writing.jl`) come colonna di termini con il loro segno: volume in alveo a fine
  riempimento (+), entrato da monte (+), uscito a valle (−), affluenti (+), scambio con la piana (±), volume in alveo
  alla fine (−) (aree delle tabelle per la lunghezza delle celle); sotto, la somma, che deve essere zero (tre
  decimali e frazione del volume da monte, avviso oltre lo 0,1%). Con lo scambio `tabella` controlla anche che il serbatoio della
  piana contenga l'acqua uscita e non rientrata dall'inizio. Nelle prove con sfioro e tabella l'errore è 0,0000%.

## Il metodo numerico

- Schema **semi-implicito**: avvezione esplicita (flusso tipo Rusanov), attrito implicito,
  equazione della quota risolta con Newton e algoritmo di Thomas (tridiagonale).
- **Derivata dell'area nel Newton:** `dΩ/dη` è la pendenza Ω_s della tabella (`AREA_SLOPE`, `subroutines.jl`: colonna 4
  della riga in uso, 0 sotto la prima quota, ultimo tratto oltre l'ultima), non più la larghezza W (colonna 9). È
  coerente con l'area della tabella: con W sul Brenta completo il riempimento non chiudeva il bilancio
  ingressi-uscita. I risultati salvati fino a `a929a75` (Test_Brenta, `output/`, `calibrazione_scambio/`) sono fatti
  con W.
- **Lettura delle tabelle** (`READ_VALUES`): le tabelle sono trasposte (`data[colonna, riga]`, più
  veloce in Julia) e la riga si cerca con `FIND_ROW`, che parte dall'ultima riga usata e altrimenti
  usa la ricerca binaria. Interpolazione lineare con le colonne `_s`. Sotto la prima quota si usa la
  prima riga; **oltre l'ultima quota si estrapola con la pendenza dell'ultimo tratto** (calcolata
  dai valori delle ultime due righe).
- **Grandezze alle interfacce** (`INTERFACES!`, da `fc728e7`): **area** upwind (dalla cella a monte) solo nel
  riempimento, così una cella non cede più acqua di quanta ne ha, e **media delle due celle in simulazione**; **attrito
  upwind** in entrambe le fasi; media per β e Rh.
  - Con l'area upwind anche in simulazione, sul Brenta completo nel tratto ripido a gradini (sezioni 260-320) con passi
    oltre circa 7 s nasceva un'instabilità che svuotava le celle (tiranti negativi, portate di migliaia di m³/s); con la
    media è stabile anche con dt massimo 60 s.
  - L'attrito con la media fa svuotare la prima cella del ramo (ingresso della diversione, poco profonda e ripida), che
    riceve l'attrito basso della cella a valle: per questo resta upwind.
  - Con la media su attrito e area e celle lunghe rispetto a y/S (circa dx > 0,6·y/S) compariva un **dente di sega** nei
    tratti poco profondi del Test_Brenta; sul canale rettangolare di prova (velo di 10 cm su 30 km) l'upwind su area e
    attrito **insieme** andava in NaN. Le prove del Test_Brenta sono state fatte con area e attrito upwind.
- **Passo temporale** (da `fc728e7`): `dt = CFL·dx/(2·amax)`, con CFL 0,6 nel riempimento (massimo 5 s) e 0,95 in
  simulazione (massimo la riga 7); `amax` è la velocità d'onda massima `β·|u|` dei canali e dx la lunghezza minima tra
  celle e distanze tra le sezioni. Prima era `CFL·dx/amax`. Il passo viene anche accorciato per arrivare agli istanti
  di salvataggio (riga 17).
- **Newton** (da `fc728e7`): si ferma quando la norma del residuo della continuità scende sotto `TOL_NEWTON = 1e-9` m²
  oppure, sotto 1e-6, smette di diminuire (limite dell'arrotondamento); al massimo 100 iterazioni. Prima la soglia era
  1e-14, mai raggiunta, e ogni passo faceva 100 iterazioni.
- **Output** (`writing.jl`): i file restano aperti per tutta la simulazione e si scrive solo agli istanti di
  salvataggio (riga 17), con flush; la prima riga è lo stato iniziale, l'ultima lo stato finale.
- **β** entra nel flusso convettivo (`β·u·q`) e nella velocità d'onda di Rusanov (`β·|u|`): con β > 1
  il passo temporale si accorcia (a 50 m da circa 25 a 21-23 s).

### Condizione al contorno di valle

- La portata in uscita è esplicita, di moto uniforme, con l'attrito della tabella dell'ultima sezione:
  `qstar[imax+1] = UNIFORM_DISCHARGE(A_int, den_γ_int, bx[imax])`, cioè `Q = A·√(g·jden·S)`, con area e
  `jden` dell'ultima sezione al passo precedente e S = `local_slope` dell'ultima sezione.
- Siccome `calcolo_tabelle_daBM` ricava il `jden` dell'ultima sezione proprio con quella pendenza, la
  portata in uscita segue la **scala di deflusso degli scalini 2D** in S6000, senza tarature a mano.
- **Prima** si usava Manning con il Ks 33 di `settings.txt` (riga 23 del formato vecchio, poi tolta):
  `Q = A·Ks·√S·Rh^(2/3)` (la riga è rimasta, commentata). A 50 m dava in S6000 tiranti 10-13 cm più alti
  del 2D.
- Nelle tabelle `Brenta_completo_40_20h_EN` anche l'ultima sezione (B33800) ha Ks = 30: l'uscita è quindi il moto
  uniforme con Ks 30 e la pendenza locale dell'ultima sezione.
- **Attenzione:** le tabelle delle altre geometrie (`S_200m`, rettangolare, `vaia`) hanno ancora il
  `jden` dell'ultima sezione ricavato con la pendenza del pelo libero. Con il codice attuale la loro
  uscita non è più quella dei risultati salvati (a 200 m la tabella dà un Ks di circa 18 invece di 33).
  Prima di riusarle vanno ricostruite come quelle a 50 m.

## Condizioni iniziali (riempimento)

1. **Partenza dalle portate cumulate.** La portata alle interfacce è la prima portata dell'idrogramma
   di monte più gli affluenti entrati più a monte (solo se la riga 9 è `si`). In ogni sezione il
   tirante è quello di **moto uniforme** per la portata media della cella, con la pendenza locale e
   l'attrito delle tabelle (`UNIFORM_LEVEL`, bisezione con `UNIFORM_DISCHARGE`), e non sotto
   `y_ini = 0.0` m (quindi nessun tirante minimo). La vecchia partenza (velo costante) è commentata.
   - Prima si usava Manning con il Ks di `settings.txt` (33), mentre nelle tabelle del Test_Brenta
     il Ks ai tiranti iniziali va da 1,9 a 50 (mediana 16): nel fittizio_1 al primo passo la portata
     crollava fino a 0,19 m³/s. Con l'attrito delle tabelle resta tra 3,98 e 6,43 m³/s.
   - La bisezione suppone che la portata di moto uniforme cresca con la quota: con il Ks variabile
     delle tabelle non è garantito, ma sul Test_Brenta ha funzionato.
2. **Nessuna rampa:** portata di monte e affluenti sono al loro primo valore da subito. Passo massimo
   `dt_riempimento = 5` s.
3. **Arresto** quando valgono tutte insieme:
   - sono passati almeno `T_assestamento = 3600` s;
   - il livello è fermo: ogni `T_fermo = 1800` s si confronta con quello di inizio finestra, e deve
     essere cambiato meno di `tol_fermo = 0,1 m` in tutte le sezioni;
   - l'uscita è uguale agli ingressi (monte + affluenti − sfioro) entro lo 0,1%.

   Fino a `a929a75` si chiedeva anche `|q − qn| < 0,01` in tutte le celle e `tol_fermo` era 1 mm: sul Brenta completo
   il riempimento non si chiudeva (oscillazioni locali, per esempio B13000-B13450, e una differenza fissa di circa
   7,7 m³/s nelle celle del Centa). È il criterio `ICCRIT=livelli`, `ICTOL=0.1` delle prove sul Brenta completo.
   Le descrizioni del riempimento sul Test_Brenta qui sotto si riferiscono al criterio vecchio.

   Poi tempo e contatori ripartono da zero e inizia la simulazione vera.

In un tratto **non prismatico** il moto uniforme sezione per sezione non è l'equilibrio: durante il
riempimento il tratto si assesta (rigurgiti) e trattiene acqua. Anche a valle degli affluenti
la partenza cumulata non è l'equilibrio. Per partire ancora più vicini servirebbe un profilo di moto permanente.

**Perché così** (prove in copie temporanee, grafici in `output/IC/Test_Brenta_vaia/` e
`output/IC/rettangolare_vaia/`, con gli affluenti `vaia` e portata di monte `vaia/Caldonazzo.csv`):
- Prima c'era una rampa di 6 h in cui gli affluenti salivano da 0 al primo valore. Inserirli uno alla
  volta allunga il riempimento di 3-4 volte e con dt 60 s va in NaN o non converge.
- Con le portate cumulate lo stato finale è identico a quello con la rampa. Il livello è entro 1 mm
  dall'equilibrio a 1,73 h invece di 7,35 h (Test_Brenta) e a 4,67 h invece di 10,39 h (rettangolare):
  circa 5,6-5,7 h in meno (`7_assestamento.png`, `8_rampa_e_assestamento.gif`).
- Il solo criterio su portata e bilancio scattava troppo presto: nel rettangolare a 2,76 h, con il
  livello ancora a 6 mm dall'equilibrio. Da qui la durata minima e il controllo sul livello.
- Con il codice attuale il riempimento finisce a 2,5 h nel Test_Brenta con affluenti e nel fittizio_1,
  a 5,5 h nel rettangolare con affluenti, con lo stato finale entro 0,03 mm dall'equilibrio. Le
  simulazioni successive coincidono con quelle fatte con la rampa (scarti sotto 1 mm e 0,03 m³/s).
- Nel Test_Brenta con affluenti al primo passo l'uscita arriva a 50 m³/s (contro 36): la condizione
  al contorno di valle usava il Ks 33 di `settings.txt`, la tabella nell'ultima sezione circa 18
  (prova fatta prima della condizione di valle attuale).

## Affluenti

- Elencati nel **file degli affluenti** (riga 4 di `settings.txt`): CSV con l'intestazione `nome,idrogramma,sezione`
  e una riga per affluente, da monte a valle, letto da `READ_TRIBUTARIES` (`module.jl`). Quanti sono e dove entrano lo
  decide il file: per cambiarli non si tocca il codice. Con `nessuno` nessun affluente.
- `sezione` è il numero della sezione di sbocco (1 … imax); se è vuota l'affluente k dell'elenco va in
  `round(k*imax/(n_aff+1))`, cioè distribuito uniformemente come prima. `input/idrogrammi/vaia/affluenti.csv` ha i 18
  affluenti dell'evento Vaia nell'ordine di prima, tutti senza sezione.
- Il file è controllato all'avvio: file mancante, idrogramma mancante, sezione fuori dal tratto o non numerica, numero
  di colonne sbagliato fermano il programma con il numero di riga.
- Quelli con picco ≥ 10 m³/s entrano su 3 sezioni (`semi_aff`, `ncel_aff`), gli altri su una.
- Entrano solo come sorgente nella continuità (`rhs += dt/dx * Q_aff`), senza quantità di moto.
  `CHANNEL_TRIBUTARIES!` (nel solutore) distribuisce le portate degli affluenti sulle celle del loro canale; in
  simulazione si interpolano con `LAGRANGE_INTERPOLATION!` al tempo `time + dt − ritardo` (`DELAYED_INFLOW`, colonna
  facoltativa `ritardo_[min]` del file degli affluenti).
- Si accendono e spengono con la **riga 9 di `settings.txt`** (`con_affluenti` in `Parametri`), che
  vale per stato iniziale, riempimento e simulazione. Con `no` il file degli affluenti non viene letto.
- **Verifica del passaggio al file** (copie temporanee, codice prima e dopo): con i 18 affluenti senza sezione i
  risultati sono identici byte per byte con gli affluenti spenti (`fittizio_4`, `tabella`) e accesi (`fittizio_1`,
  `tabella` e `sfioro`, 3000 passi); `calibrazione_scambio/esegui.jl` riproduce byte per byte
  `output/Volume_in_out/svuotamento_32h/fittizio_1`. Con sezioni scelte gli affluenti entrano dove indicato.
- **Affluenti e scambio `tabella` insieme divergono** (già con il codice precedente): nel `fittizio_1` con i 18
  affluenti Vaia il passo va quasi a zero (circa 230 000 passi) e l'errore del bilancio esplode. Con `sfioro` la prova
  limitata a 3000 passi è regolare. Da capire.

## Ramo secondario (Brenta Vecchio)

Nella geometria completa del Brenta (`Brenta/Brenta_completo_*`, 738 sezioni) e in `Brenta/Brenta_caldonazzo_borgo`
(414, tolta dal repository in `fc728e7`) le sezioni con asta `V` in `topologia_sezioni.csv` sono il Brenta Vecchio, che si stacca dal Brenta tra B13200 e
B13250 e rientra in B16100. Si attiva con la riga 16 di `settings.txt`, che punta a un file del ramo (CSV, una riga):

```
nome,asta,sezione_diversione,sezione_rientro,portata_portata
BrentaVecchio,V,B13250,B16100,input/hq_relations/qq_diversione.csv
```

- `READ_BRANCH` (`module.jl`) legge il file e `topologia_sezioni.csv` (nella cartella della geometria): le sezioni del
  ramo devono essere le ultime e consecutive (678-738 nella completa, 355-414 in Caldonazzo-Borgo), tutte le altre
  formano il principale; diversione e rientro sono nomi di sezioni del principale (266 e 323 in entrambe).
- Il solutore tratta ogni canale con le stesse funzioni (`Canale`, `INTERFACES!`, `SOLVE_CHANNEL!` nel solutore) e lo
  stesso schema: dt comune ai due canali (il minimo dei due Courant), poi **prima il ramo e poi il principale**, anche
  nel riempimento.
- **Monte del ramo:** la portata della curva `qq_diversione.csv` (interpolazione lineare; oltre l'ultimo punto la
  stessa frazione) per la portata del principale sull'interfaccia a monte della cella di diversione, al passo
  precedente (`INTERP_QQ`). Il principale la perde nella cella di diversione (sorgente negativa nella continuità).
- **Valle del ramo trasparente:** uscita di moto uniforme come il principale; quello che esce entra nel principale
  nella cella di rientro, nello stesso passo.
- Le celle di diversione e di rientro non scambiano con la piana (`senza_scambio`); il serbatoio della piana è unico
  per i due canali. Gli affluenti con sezione nel ramo entrano nel ramo, e quelli su 3 celle non escono dal canale.
- Stato iniziale: prima il ramo, con la diversione data da monte più affluenti entrati prima della diversione, poi il
  principale. Arresto del riempimento: portata e livello fermi in tutti e due i canali, uscita del principale uguale
  agli ingressi. Bilancio di massa: volume di tutti e due i canali (diversione e rientro si annullano).
- Output del principale nella cartella della riga 5, del ramo in `<cartella>/ramo/` (stessi file). Gli strumenti in
  `strumenti/` leggono solo il principale, e con il ramo la geometria ha più sezioni delle colonne di `eta.csv`: non
  sono ancora adattati.
- Senza ramo (riga 16 `nessuno` o vuota) c'è un solo canale con tutte le sezioni e i risultati sono quelli di prima.

## Ponti (condizioni al contorno interne)

Da `c105d4c`. Ogni ponte sta su un'interfaccia del canale principale, tra la sezione di monte m e la successiva m+1.
Sull'interfaccia **non si risolve la quantità di moto**: la portata è quella della scala di deflusso del ponte al
livello della sezione di monte, `Q = Q_hq(η_m)`, trattata in modo **implicito** nel Newton. È lo stesso schema del 2D
(`hqrelation_linked`, che impone la scala sulla nodestring di monte del ponte).

- **File dei ponti** (riga 18 di `settings.txt`, letto da `READ_BRIDGES` in `ponti.jl`): CSV con l'intestazione
  `nome,sezione_monte,scala_di_deflusso`, una riga per ponte; `sezione_monte` è un nome di `topologia_sezioni.csv`
  (accanto alla geometria) del canale principale, la scala un file `quota, portata` senza intestazione (separatori
  virgola, spazi o tabulazione; il BOM UTF-8 è ignorato). File, sezione o scala mancanti fermano il programma.
- **Scala** (`READ_HQ`): punti ordinati per portata, tolti quelli con quota non crescente (il Newton vuole Q crescente
  con il livello; all'avvio sono stampati: un punto a 125-150 m³/s in P13, P17 e Bordignon), aggiunto il punto Q = 0
  alla quota del talweg della sezione di monte. `Q_HQ` interpola linearmente e dà anche dQ/dη; oltre l'ultimo punto
  estrapola con l'ultimo tratto.
- **Nel passo** (`SOLVE_CHANNEL!`): dalle continuità delle celle m e m+1 si tolgono il termine di quella interfaccia
  nel termine noto (`qstar/(1+dt·γ)`) e l'accoppiamento lineare tra η_m e η_m+1 (`cc[m]`, `aa[m+1]` e la loro parte in
  `bb`). A ogni iterazione del Newton si aggiungono `+Δt/Δx_m·Q_hq(η_m)` al residuo della cella m (diagonale
  `+Δt/Δx_m·dQ/dη`) e `−Δt/Δx_m+1·Q_hq(η_m)` a quello della cella m+1 (sottodiagonale `−Δt/Δx_m+1·dQ/dη`, nel
  vettore `jaa`, perché la sottodiagonale dello jacobiano non è più quella lineare `aa`). Il sistema resta
  tridiagonale (Thomas). Alla fine `q[m+1] = Q_hq(η_m)`: la stessa portata esce da m ed entra in m+1, la massa si
  conserva. Vale anche nel riempimento.
- **Posizioni** (`input/ponti/ponti_brenta_completo.csv`, per le geometrie `Brenta_completo_*`): dalle nodestring
  `<ponte>_monte` e `<ponte>_valle` della mesh 2D `10_computational-mesh.2dm` (nella cartella del progetto, non
  committata: le sue nodestring delle sezioni hanno gli stessi nomi del 1D), proiettate sull'asse delle sezioni;
  il ponte va sull'interfaccia 1D più vicina (2-18 m):

  | Ponte | Interfaccia | Scala |
  |---|---|---|
  | P13 (Cervia) | B03850 \| B03900 | `hq_P13_cervia_dtm.csv` |
  | P17 | B07050 \| B07100 | `hq_P17_dtm.csv` |
  | P20 | B09800 \| B09850 | `hq_P20_dtm.csv` |
  | P27 | B11450 \| B11500 | `hq_P27_dtm.csv` |
  | Bordignon | B16200 \| B16250 | `hq_P_bordignon_Press.csv` |
  | Filippini | B33100 \| B33150 | `hq_Pfilippini.csv` |

  Una prima stima dalla mesh `DA_VEDERE/mesh/10_computational-mesh.2dm` (nomi delle sezioni diversi) li metteva una
  sezione più a valle (salvo Bordignon): lì il confronto con il 2D peggiorava, perché vicino al ponte il pelo libero 2D
  cambia di 0,1-0,4 m in 50 m.
- **Verifiche** (Vaia, copie temporanee): con la riga 18 `nessuno` il codice dà `output/vaia` byte per byte; con i
  ponti nessun NaN, bilancio +0,000 m³, 15-17 s di calcolo. **Il 2D sulla nodestring di monte di ogni ponte segue la
  scala esattamente** (scarto 0,000 m): impone davvero queste scale. Livello 1D nella sezione di monte meno 2D sulla
  nodestring di monte, per portate 2D sotto 20 m³/s: senza ponti da +0,12 a +0,27 m, con i ponti da −0,02 a +0,00 m
  (Filippini −0,01 m tra 20 e 40 m³/s); tra 40 e 80 m³/s da −0,01 a +0,09 m.
- **Effetto** (`output/vaia/grafici/1D_con_senza_ponti.*`): solo locale, a monte di ogni ponte per 0,4-2 km. Livello
  massimo a monte con − senza: P13 +0,07 m, P17 −0,20, P20 +0,86 (la scala sale di quasi 2 m tra 30 e 40 m³/s),
  P27 −0,66, Bordignon −0,72, Filippini −0,08 m; a valle dei ponti sotto 6 cm; colmo cambiato meno di 0,4 m³/s; in
  uscita (B33800) 196,49 m³/s alla stessa ora in tutte e due.
- **Limite: l'imbocco.** Nei 10-20 m prima della nodestring il 2D ha una caduta del pelo libero (l'acqua accelera per
  entrare nella luce): nella sezione 1D di monte il 2D sta 0,2-0,4 m sopra la scala a P13 e P27, 0,1-0,2 a Bordignon e
  Filippini, 2-8 cm a P17 e P20. Il 1D dà a tutta la cella il livello del ponte, quindi lì sta più basso: scarto
  quadratico medio del livello nella sezione di monte, senza → con ponti, P13 0,10 → 0,28 m, P17 0,17 → 0,06, P20
  0,41 → 0,17, P27 0,16 → 0,32, Bordignon 0,25 → 0,20, Filippini 0,08 → 0,15 m. Sul tratto intero non cambia
  (scarto quadratico medio mediano 0,112 → 0,110 m). Una correzione possibile, non fatta: applicare la scala al
  livello della sezione più la caduta di imbocco ricavata dal 2D.
- Solo nel canale principale (non nel ramo); le posizioni dipendono dalla geometria, come le sezioni degli affluenti.

## Scambio laterale con la piana (esondazione e rientro)

Scelto con la riga 10 di `settings.txt`: `sfioro`, `tabella` o `nessuno`. In tutti i casi è un termine
sorgente nella sola continuità, esplicito (`eta` del passo precedente), salvato in `Q_lat.csv` (positivo se
l'acqua entra) e compreso nel bilancio del riempimento. Con `sfioro` i risultati sono identici byte per byte a
quelli del codice precedente (controllato sul `fittizio_1` e sul `fittizio_3`).

### Sfioro sugli argini (`sfioro`, solo uscente)

- Sfioro libero sugli argini, formula 16 di `reference/siviglia_stocchino_colombini_ASCE2009.pdf`:
  `q_l = Cd·√(2g·Y₀³)` [m²/s], con `Cd = 0.385` e `Y₀` tirante sopra la cresta (`FREE_OVERFLOW`).
- Un contributo per ogni argine superato: `Q_lat = (q_dx + q_sx)·dx_int`, cioè lo sfioro interessa
  tutta la lunghezza della cella con lo stesso `Y₀`.
- Entra solo nella continuità, come gli affluenti ma con segno opposto (`rhs -= dt/dx * Q_lat`), ed è
  esplicito (`eta` del passo precedente). È attivo anche nel riempimento e compare nel suo bilancio.
- L'acqua uscita non rientra: non ci sono golene né sfioro rigurgitato.
- Il grafico 8 di `confronto_reference.jl` ricava lo sfioro da `eta.csv` con la stessa formula: con lo scambio
  `tabella` quei valori non valgono (usare `Q_lat.csv`).

### Scambio dalla tabella ΔQ con il serbatoio della piana (`tabella`)

Idea: negli scalini 2D, a moto permanente, la portata cambia lungo il tratto solo per lo scambio con la piana,
quindi ΔQ = Q della sezione − Q della sezione precedente (colonne 13-14 delle tabelle `S_50m_q2`) è lo scambio
del tratto con il suo segno: negativo dove l'acqua esce, positivo dove rientra, in funzione del livello. Non
servono la formula dello sfioro né le quote degli argini.
- `READ_EXCHANGE` (`subroutines.jl`) legge ΔQ al livello della sezione e lo mette nella cella della sezione; sotto
  la prima quota la prima riga, **oltre l'ultima quota l'ultimo valore, senza estrapolare**.
- **Da solo è instabile:** dove l'acqua rientra ΔQ cresce con il livello, il livello cresce con i rientri, e il
  modello crea acqua (prova sul `fittizio_1`: a 4-5 km 93-95 m³/s con 81 in ingresso, divergenza a 6,4 h, senza
  NaN ma con il passo che va a zero).
- Per questo c'è un **serbatoio virtuale unico per tutto il tratto** (la piana): le uscite (ΔQ < 0) sono quelle
  della tabella e vanno nel serbatoio; i rientri (ΔQ > 0, solo dove la tabella li prevede) sono ridotti tutti
  della stessa frazione in modo da non superare quanto il serbatoio può restituire. Parametri (righe 11-15):
  - **soglia** [m³]: la piana trattiene i primi m³ usciti, rientra solo il volume oltre la soglia;
  - **T** [h]: rientro al massimo (V − soglia)/T (0 = subito tutto ciò che è disponibile);
  - **τ** [h]: ritardo di percorrenza, l'acqua uscita arriva al serbatoio dopo τ (storia del volume uscito,
    `VOLUME_AT`; il tempo conta anche il riempimento);
  - **rilascio lento** [h]: la parte sotto la soglia torna al fiume in questo tempo, nelle sezioni di rientro con
    pesi proporzionali al ΔQ massimo positivo della tabella (`w_rientro`), anche quando la tabella non chiede
    rientri (ramo calante, fra due onde);
  - **serbatoio attivo** (`si`/`no`, `piana_attiva`): la parte oltre la soglia rientra comunque al ritmo
    (V − soglia)/T; quello che la tabella non chiede (`Q_extra`, ramo calante) va nelle sezioni di rientro con gli
    stessi pesi `w_rientro`. Senza, dopo il colmo la tabella smette di chiedere rientri e l'acqua oltre la soglia
    resta ferma nel serbatoio. Con `no` i risultati sono identici byte per byte a quelli di prima.
- Tarati sui fittizi 1-4 con le tabelle `S_50m_q2`: **soglia 150 000 m³, T = 0,5 h, τ = 1 h, rilascio lento 32 h,
  serbatoio attivo** (il rilascio lento tarato dopo, con gli altri fissi; con il serbatoio attivo T e soglia sono
  stati ritarati e restano gli stessi). Tutta la taratura (115 combinazioni, circa 480 simulazioni, tutte stabili
  e con il bilancio chiuso) è in `calibrazione_scambio/` con codici, risultati, grafici 1-13 e `leggimi.md`. Medie sui quattro scenari:

  | Scambio | NSE in S6000 | Errore del colmo lungo il tratto | Errore del livello |
  |---|---|---|---|
  | sfioro (tabelle q2) | 0,937 | – | – |
  | tabella, serbatoio con T = 0 | 0,926 | 4,18 m³/s | 5,9 cm |
  | tabella, solo T = 4 h | 0,986 | 1,86 m³/s | 3,6 cm |
  | tabella, soglia 150 000 m³, T = 1 h | 0,989 | 1,11 m³/s | 3,3 cm |
  | tabella, soglia 150 000 m³, T = 0,5 h, τ = 1 h | 0,991 | 1,02 m³/s | 3,1 cm |
  | tabella, come sopra con rilascio lento in 32 h | 0,994 | 1,05 m³/s | 3,2 cm |
  | **tabella, come sopra con il serbatoio attivo** | **0,998** | **1,08 m³/s** | **2,7 cm** |

  - Colmo in S6000, 2D → 1D tarato: 69,3 → 69,9; 63,6 → 63,4; 81,7 → 81,8; 78,6 → 77,3 m³/s (`fittizio_4`: 2ª
    onda; 77,9 senza serbatoio attivo). Con lo sfioro era circa 60 in tutti.
  - Con T = 0 tutta l'acqua uscita rientra subito (colmo in uscita uguale a quello in ingresso): le tabelle
    descrivono la piana già piena. Con il solo T il rientro è graduale e troppo presto; nel 2D arriva a scatto,
    quando la piana si è riempita. Nel 2D il volume che resta fuori è simile nei quattro scenari (154-215 mila
    m³), da qui la soglia.
  - Il ritardo cambia poco gli indici medi ma porta il rientro al momento giusto: in S4200 la portata supera
    67 m³/s 44-50 min prima del 2D senza ritardo, 1-7 min dopo con τ = 1 h.
  - Senza rilascio lento la parte sotto la soglia non torna mai: nella seconda onda del `fittizio_4` il rientro
    arrivava 112 min prima del 2D e nel `fittizio_2` non rientrava niente. Con il rilascio lento in 32 h l'anticipo
    della seconda onda scende a 23 min (prime onde: 4-11 min dopo il 2D), quello della discesa in S6000 (portata
    sotto 50 m³/s) da 39 a 32 min, e nel `fittizio_2` rientrano 47 000 m³ (2D 51 000). Un rilascio più veloce
    (4 h) dà la discesa quasi esatta ma il rientro 48 min tardi.
  - Con il serbatoio attivo l'anticipo della discesa in S6000 scende da 32 a 14 min in media (36 → 20, 10 → 10,
    36 → 4, 36 → 20 e 39 → 15 min per `fittizio_1`, 2, 3 e le due onde del 4), l'errore sull'istante del rientro in
    S4200 da 12 a 7 min, lo scarto quadratico medio della quota nella GIF 9 da 4,8 a 3,9 cm (`fittizio_1`). Con T o
    soglia più grandi il serbatoio restituisce acqua prima del colmo e i colmi calano.
  - Limiti: nel ramo calante il 1D scende ancora 14 min prima in media (20 nel `fittizio_1`, in parte per l'invaso
    del canale che manca anche a monte del rientro: 15-24 min già a 2,4-3,5 km); il 1D fa uscire il 10-35% di acqua
    in meno del 2D; un solo serbatoio per tutto il tratto; quattro parametri
    tarati e verificati sugli stessi quattro scenari.

## Brenta completo: geometrie, riferimenti e risultati

Configurazione di lavoro attuale (vedi "settings.txt"): 34 km da Caldonazzo (B00000) a B33800, più il Brenta Vecchio
(V00000-V03000), 18 affluenti con sezioni e ritardi in `affluenti_completo.csv`, ramo secondario e ponti.

- **Geometrie** (`input/geometria/Brenta/`, tutte con 738 sezioni e circa 42 righe per sezione):
  - `Brenta_completo_40_20h_EN/` (da `6173009`, quella in uso): geometria con Engelund e **Ks = 30 costante** in tutte le
    sezioni e a tutti i livelli (`jden = 30²·RH^(4/3)/g`). Senza i salti di Ks tra righe vicine delle tabelle con il Ks
    equivalente dal 2D, le oscillazioni da attrito esplicito (B13100, B29300) non nascono; insieme alle correzioni di
    `fc728e7` (area media in simulazione, dt) la simulazione di Vaia è stabile con dt massimo 60 s;
  - `Brenta_completo_40/` (40 scalini, Ks equivalente dal 2D, da 0,1 a 324 nelle righe estreme): con il codice di prima
    oscillava in B13000-B13450 e B29150-B29500;
  - `Brenta_completo_40_20h_EN_Fr/`: due tabelle, `tabella_sezioni_lenta.csv` e `tabella_sezioni_veloce.csv`, a 16
    colonne (in più `Fr, Fr_s`); il codice non le usa.
- **Riferimenti 2D** (`reference/Brenta_completo/`): un'uscita ogni ora; Vaia 0-139 h. Contengono anche le nodestring dei
  ponti (`P13_monte_idrometro_Ponte_Cervia`, `P17_monte`, `P17_valle`, …, `Ponte_Bordignon_monte`,
  `Ponte_Filippini_monte`), degli idrometri e della diversione.
- **`output/vaia`** (`ce643e5`, codice di `fc728e7`, senza ponti): riempimento finito a 8 932 s, 557 righe (ogni 900 s,
  0-139 h), bilancio +0,000 m³ (1,2·10⁻¹³ del volume da monte), circa 14 s di calcolo con la compilazione.
  Confronto con il 2D (canale principale, dalla prima ora): livello 1D − 2D medio −0,08 m, scarto quadratico medio
  mediano 0,11 m; colmo 1D in media 7 m³/s sopra il 2D, crescente verso valle (B33800: 196,5 contro 188,8 m³/s; Borgo
  B16550: 74,4 contro 69,4). Sul ramo crescente il 1D anticipa il 2D, quindi allo stesso istante ha più portata e
  livello.

## Test_Brenta (6 km): risultati e analisi precedenti

**Materiale storico.** Da qui fino a "Costruzione delle tabelle" compresa si descrive il lavoro sul Test_Brenta (tratto
di 6 km, sezioni S0050-S6000), con il codice di allora. Geometrie (`input/geometria/Test_Brenta/`), output
(`output/S_50m/`, `S_200m/`, `S_50m_hq/`, `Volume_in_out/`, `IC/` …) e i riferimenti `ns_channel_*` sono stati tolti dal
repository in `fc728e7` e restano nella storia di git; i riferimenti dei fittizi sono in `reference/fittizi_ns_50/`.

La configurazione di lavoro di allora era quella a 50 m (vedi "Scenari fittizi con la geometria a 50 m").
I risultati di questa sezione e degli scenari a 200 m sono **precedenti** alla condizione di valle
attuale: sono fatti con il Ks 33 di `settings.txt` all'uscita, e il loro confronto con il 2D usa i
riferimenti vecchi (mesh 2D precedente a `23c5d31`).

**Test_Brenta a 200 m:**
- tratto di 6 km, 30 sezioni ogni 200 m (S0200-S6000), in `input/geometria/Test_Brenta/S_200m/`;
  tutti i risultati qui sotto sono con questa geometria (con quella a 50 m ci sono solo gli scenari
  fittizi, vedi "Scenari fittizi con la geometria a 50 m");
- tabelle da `calcolo_tabelle_daBM`;
- idrogramma `input/idrogrammi/prova_tratto_brenta/piena.csv` (5,07 → 83,34 m³/s a 7 h, durata 24 h);
- Ks 33 all'uscita, dt massimo 60 s, upwind, nessun affluente;
- output in `output/tratto_brenta_sfioro/`, con lo sfioro sugli argini (configurazione corrente);
- `output/tratto_brenta/` conserva i risultati **senza sfioro**: non va sovrascritta. Per rifarli
  serve una geometria a 4 colonne e un'altra cartella alla riga 5 di `settings.txt`.

**Con lo sfioro sugli argini** (`output/tratto_brenta_sfioro/`; i risultati nell'elenco più sotto
sono invece **senza sfioro**):
- colmo in S6000 da 83,15 a 70,49 m³/s (−15%), a 7,47 h invece che a 7,55 h: il ritardo quasi non cambia;
- esce il 4,4% del volume entrato (circa 119 000 m³), quasi tutto da S0800 e S1000 sull'argine destro;
- portata uscente massima 12,8 m³/s; sfiorano solo S0600, S0800, S1000, S1200 e S2000;
- bilancio di massa chiuso e nessuna oscillazione con dt = 60 s;
- il livello supera ancora la quota massima delle tabelle in 5 sezioni (3, 6, 7, 10, 11), al massimo di 2,3 cm;
- grafico del confronto con e senza sfioro: `output/tratto_brenta/grafici/10_effetto_sfioro.png`
  (fatto una tantum sulla prova temporanea: `strumenti/grafici_simulazione.jl` non lo rigenera);
- animazioni della piena 2D in `output/tratto_brenta_sfioro/grafici/`: `10_piena_2D.gif` (solo 2D) e
  `11_piena_1D_2D.gif` (1D con sfioro e 2D insieme, con la differenza di quota). Fatte una tantum:
  livelli e portate 2D vengono da `../Test_Brenta/results/inputs/ns_channel_piena_results.h5`
  (30 sezioni, un'uscita ogni 900 s), perché `calcolo_tabelle_daBM/input/S_0200_6000/`
  contiene gli **scalini di portata** per le tabelle, non la piena. Differenza di quota 1D − 2D:
  scarto quadratico medio 6 cm, massimo 27 cm (x = 5,8 km, t = 11,25 h, 1D più basso);
- evoluzione del riempimento in `output/tratto_brenta_sfioro/grafici/`: `12_spinup_convergenza.png` e
  `13_spinup_animazione.gif` (dagli `IC_*.csv`, con `strumenti/grafici_spinup.jl`). I criteri di arresto su portata e
  bilancio sono soddisfatti da 2,95 h; il riempimento dura 6 h solo per `T_riempimento`.

Risultati senza sfioro:
- **Riempimento:** finisce a 6 h, senza NaN.
- **Il modello 1D quasi non lamina:** colmo da 83,34 a 83,15 m³/s, con un ritardo di circa 33 min sui 6 km.
- **Confronto con il 2D** (`reference/ns_channel_piena_discharge.csv`, sezione S6000), con il
  colmo 2D di 66,28 m³/s a 9,00 h:

  | Modello 1D | Colmo [m³/s] | Istante [h] | Differenza colmo | Volume | RMSE [m³/s] | NSE |
  |---|---|---|---|---|---|---|
  | Senza sfioro | 83,15 | 7,53 | +25,5% | +5,7% | 6,05 | 0,933 |
  | Con sfioro | 70,49 | 7,45 | +6,4% | +1,1% | 2,98 | 0,984 |

  Grafici: `output/tratto_brenta/grafici/` senza sfioro, `output/tratto_brenta_sfioro/grafici/` con sfioro.
- **Nel 2D** il colmo cala soprattutto nei primi 2,4 km (da 80,6 a 66,3 m³/s), poi resta costante, con
  un ritardo di 120 min dalla prima all'ultima sezione (28 min nel 1D con sfioro). L'idrogramma in
  S6000 ha un plateau intorno a 66 m³/s fino a circa 10,5 h. In S6000 transita il 94,5% del volume
  entrato, più del 93,2% di S3000: nei tratti a valle l'acqua sembra rientrare nel canale. Il 1D non
  ha questo rientro, e dopo le 10 h la sua portata è più bassa del 2D fino a 8 m³/s.
- **Nel 1D** al colmo il livello supera la quota massima delle tabelle nelle sezioni 2-17, di 3-24 cm:
  lì i valori sono estrapolati e non c'è nessuna golena.
- Nel riferimento attuale le colonne `Q_P17_*` hanno lo stesso colmo di S3000 (66,29 m³/s a 8,75 h).

**Canale rettangolare di prova** (`input/geometria/rettangolare_L30km_dx200`, 30 km, B = 10 m,
pendenza 0,003, Ks 33, idrogrammi `vaia` con 18 affluenti), risultati in `output/rettangolare/`:
- **Confronto dx** 20 / 100 / 200 m: picchi entro lo 0,05%; dx 100-200 m bastano. Tempi di calcolo:
  dx 20 circa 390 s, dx 100 circa 30 s, dx 200 circa 13 s.
- **Magre e tabelle:** con portate molto basse le tabelle con larghezza e β nulli sul fondo (sotto
  10 cm) fanno fallire Newton e non conservano la massa. Servono tabelle fisiche e fitte vicino
  al fondo. Resoconto completo in `output/rettangolare/resoconto_magra/resoconto.md`.

## Scenari fittizi

Idrogrammi di monte creati da `idromaker/main.jl` (lanciare `julia --project=. idromaker/main.jl`
dalla cartella del progetto): Gumbel con portata di base 5 m³/s e passo 900 s. Valori provati su una
copia temporanea, 1D con sfioro:

| Scenario | Caratteristiche | Durata | Colmo [m³/s] | Colmo a S6000 | Ore con sfioro | Volume sfiorato |
|---|---|---|---|---|---|---|
| `fittizio_1` | Riferimento (uguale a `prova_tratto_brenta`) | 24 h | 83,34 a 7 h | 70,49 | 4,3 | 118 940 m³ (4,4%) |
| `fittizio_2` | Come l'1, portata più bassa | 24 h | 74,83 a 7 h | 69,50 | 3,2 | 37 091 m³ (1,5%) |
| `fittizio_3` | Come l'1, colmo mantenuto per 6 h | 30 h | 83,34 da 7 a 13 h | 70,50 | 10,3 | 396 194 m³ (8,8%) |
| `fittizio_4` | Due colmi come l'1, a 7 e 22 h | 39 h | 83,34 | 70,49 | 8,7 | 239 275 m³ (4,6%) |

Nel 1D l'esondazione inizia intorno a 66 m³/s (S1000). Il colmo a valle cambia poco tra gli scenari
perché lo sfioro limita la portata a circa 70 m³/s.

**Risultati salvati e confronto con il 2D.** Le simulazioni 1D con sfioro con la **geometria a 200 m**
(fatte con il codice di `7ba5b92`, partenza da moto uniforme con rampa di 6 h) sono in
`output/S_200m/fittizio_1` … `fittizio_4`, ciascuna con la sua cartella `grafici/` (grafici 1-12, vedi
"Come si usa"). Lo stesso vale per `output/S_50m/`.

**Tempi di calcolo** (`log_tempi.txt` in ogni cartella dei fittizi, a 200 e a 50 m). Rimisurati su copie
temporanee con il codice che ha prodotto ciascun risultato, aggiungendo solo le stampe dei tempi: i
risultati rilanciati sono identici byte per byte a quelli salvati. i9-9900K, Julia 1.12.6, 1 thread,
`-O2`, seconda esecuzione nello stesso processo (cioè senza compilazione):

| Geometria | Condizioni iniziali | Simulazione |
|---|---|---|
| 200 m (rampa, 7ba5b92) | 6,0 h simulate, 4321 passi, 0,51-0,63 s | 0,27-0,32 s (24-39 h) |
| 50 m (21b8f7a, Ks 33 all'uscita) | 2,5 h simulate, 1801 passi, 0,57-0,58 s | 1,20 s (24 h) - 2,01 s (39 h) |

A 50 m la simulazione costa 4-7 volte di più (4 volte le sezioni e passo da 60 a circa 28 s); le
condizioni iniziali costano circa lo stesso perché il nuovo arresto dimezza il tempo simulato. La
prima esecuzione, con la compilazione, aggiunge 0,1-0,2 s. I `log_tempi.txt` di `output/S_50m` si
riferiscono ai run con il Ks 33 all'uscita e alle tabelle vecchie: con quelle attuali i passi sono
3532 / 3487 / 4650 / 5917 (3453 nel `fittizio_1` con il Ks 33), i tempi non sono stati rimisurati.

**Differenza di quota 1D − 2D** (dalle 3 h in poi, dopo l'arrivo del fronte 2D, su tutte le sezioni
bagnate; a 200 m con i riferimenti vecchi, a 50 m con tabelle, argini e riferimenti attuali):

| Scenario | 200 m: media / scarto quadratico medio | 50 m: media / scarto quadratico medio |
|---|---|---|
| `fittizio_1` | −0,002 / 0,069 m | −0,028 / 0,075 m |
| `fittizio_2` | +0,007 / 0,055 m | −0,012 / 0,043 m |
| `fittizio_3` | −0,023 / 0,103 m | −0,070 / 0,157 m |
| `fittizio_4` | −0,013 / 0,083 m | −0,043 / 0,104 m |

A 50 m, a valle di 3 km il 1D sta in media 5 / 2 / 13 / 8 cm sotto il 2D: è soprattutto l'acqua uscita da
S3550 che nel 1D non rientra (vedi sotto). Con le tabelle, l'argine di S2950 e i riferimenti vecchi lo
scarto medio era −3 / −11 cm sul tratto e circa −25 cm a valle di 3 km.

I riferimenti 2D `reference/ns_50_fittizio_*_discharge.csv` e `_wse.csv` hanno colonne ogni 50 m
(S0050-S6000) e sono diversi da `ns_channel_piena_discharge.csv`:
- sono stati **rifatti con la mesh e le nodestring nuove** (le stesse degli scalini da cui vengono le
  tabelle attuali, vedi "Costruzione delle tabelle"); le portate le ha messe l'utente, i livelli sono
  estratti con `strumenti/estrai_wse_2D.jl` e coincidono con l'`.h5` (controllato sul `fittizio_3`);
- il 2D **parte da alveo asciutto**: in S6000 la portata è nulla fino a 2,5 h, quando arriva il fronte,
  mentre il 1D parte con la portata di base;
- coprono tutta la piena: 24 / 24 / 30 / 39 h, un'uscita ogni 15 min;
- colmo in S6000 rispetto ai vecchi: 69,33 m³/s (era 68,14), 63,63 (64,16), 81,72 (81,71), 78,58 (78,54),
  agli stessi istanti salvo il `fittizio_3` (13,75 h invece di 13,50).

Confronto a 200 m, **con i riferimenti vecchi** (non rifatto):

| Scenario | Riferimento fino a | Colmo in S6000, 2D → 1D | RMSE [m³/s] | NSE | Volume 1D − 2D |
|---|---|---|---|---|---|
| `fittizio_1` | 24 h (completo) | 68,14 a 9,75 h → 70,49 a 7,45 h (+3,5%, 138 min prima) | 3,22 | 0,981 | +0,7% |
| `fittizio_2` | 24 h (completo) | 64,16 a 8,00 h → 69,50 a 7,48 h (+8,3%, 31 min prima) | 2,30 | 0,988 | +2,9% |
| `fittizio_3` | 30 h (completo) | 81,71 a 13,50 h → 70,50 a 8,68 h (−13,7%, 289 min prima) | 6,14 | 0,954 | −5,3% |
| `fittizio_4` | 39 h (completo) | 1ª onda 68,14 a 9,75 h → 70,49 a 7,45 h (+3,4%, 138 min prima); 2ª onda 78,54 a 24,75 h → 70,49 a 22,40 h (−10,2%, 141 min prima) | 4,32 | 0,967 | −1,9% |

Nel `fittizio_1` il ritardo del colmo dalla prima all'ultima sezione è di 165 min nel 2D e 28 nel 1D.
Nel `fittizio_4` la prima onda del 2D è uguale al `fittizio_1` (68,14 m³/s a 9,75 h in S6000). Nella
seconda, a tratto già bagnato, il colmo 2D cala fino a 66-67 m³/s nei primi 3,4 km e poi risale fino a
78-80 m³/s tra 3,6 e 4,2 km: è lo stesso rientro del `fittizio_3`. Il 1D dà 70,49 m³/s in entrambe le
onde. Il ritardo del colmo dalla prima all'ultima sezione è di 165 min nel 2D e 27-28 nel 1D, per
entrambe le onde. **Attenzione:** `confronto_reference.jl` cerca un solo colmo su tutta la simulazione,
quindi per il `fittizio_4` il grafico 8 e il "ritardo di 1065 min" di `confronto_S6000.txt` mescolano le
due onde (a monte il massimo è nella prima, a valle nella seconda). I valori per onda qui sopra sono
calcolati a parte, dividendo a 14,5 h.

Nel `fittizio_2` il colmo 2D cala da 74,3 a 64,2 m³/s nei primi 2,4 km e poi resta costante, senza
risalite: con questa portata non si vede il rientro del `fittizio_3`. Il 1D lamina meno (69,5 m³/s da
1,2 km in poi) e il ritardo del colmo dalla prima all'ultima sezione è di 60 min nel 2D e 29 nel 1D.
Anche qui il confronto è stato rifatto senza rilanciare la simulazione (vedi sotto).

Nel `fittizio_3` il 2D in S6000 resta a 62-66 m³/s fino a circa 9,5 h (sotto il 1D), poi sale fino a
81,7 m³/s, quasi tutta la portata in ingresso (83,3), e la mantiene fino a circa 15,5 h. Il colmo 2D
lungo il tratto risale da 67 a 82 m³/s tra 3,4 e 4,2 km. Con il picco lungo le aree esondate sembrano
riempirsi e l'acqua rientra nel canale a valle: il 1D non lo riproduce, perché l'acqua sfiorata non
rientra. Il ritardo del colmo dalla prima all'ultima sezione è di 360 min nel 2D e 56 nel 1D.
Il confronto è stato rifatto senza rilanciare la simulazione: con il codice attuale (partenza
cumulata, `y_ini = 0`, condizione di valle dalla tabella) un nuovo run a 200 m non riprodurrebbe i
risultati salvati. Gli strumenti leggono la geometria dalle righe 1-2 di `settings.txt`, che ora sono a
50 m: per i risultati a 200 m vanno lanciati da una copia con la geometria `S_200m`.

### Scenari fittizi con la geometria a 50 m

Risultati in `output/S_50m/fittizio_1` … `fittizio_4`, con grafici 1-13, 13_1, 13_2, animazioni e
confronti. Codice attuale: partenza dalle portate cumulate, nuovo arresto del riempimento, **condizione
di valle dalla tabella dell'ultima sezione**, β = 1, affluenti spenti, sfioro attivo, dt
massimo 60 s (con le righe 1-2 su `S_50m` e lo scenario nelle righe del monte e dell'output).
Tabelle e geometria sono quelle rifatte dagli scalini 2D con la mesh nuova, con l'argine destro di S2950
corretto (vedi "Costruzione delle tabelle"); il confronto usa i riferimenti 2D nuovi.

- Nessun NaN; riempimento finito a 2,5 h in tutti e quattro; bilancio di massa chiuso. Entrato − uscito −
  sfiorato vale 3 400-3 800 m³, ma non è un errore: è l'aumento del volume in alveo, perché a fine evento la
  portata (circa 6 m³/s) è più alta di quella iniziale (5). Con il controllo di `bilancio.txt` nel `fittizio_1`:
  variazione in alveo 3 870,4 m³, entrato − uscito − sfiorato 3 870,5 m³, errore circa 0,1 m³ (0,0000%).
- Al colmo il livello supera la quota massima delle tabelle in S2100 e S2150, di 2,5-3,5 cm (0,6-0,7 cm
  nel `fittizio_2`): lì i valori sono estrapolati. Con le tabelle vecchie non succedeva.
- **In uscita la portata si ferma a circa 60 m³/s in tutti gli scenari** (55 con le tabelle vecchie,
  circa 70 a 200 m):

| Scenario | Colmo in S6000: 2D → 1D | RMSE [m³/s] | NSE | Volume 1D − 2D | Volume sfiorato |
|---|---|---|---|---|---|
| `fittizio_1` | 69,33 a 9,75 h → 59,82 a 7,47 h (−13,7%) | 4,15 | 0,968 | −6,7% | 303 396 m³, 11,1% (12 sezioni) |
| `fittizio_2` | 63,63 a 8,00 h → 59,13 a 7,50 h (−7,1%) | 1,87 | 0,992 | −3,1% | 179 379 m³, 7,2% (8 sezioni) |
| `fittizio_3` | 81,72 a 13,75 h → 59,82 a 7,77 h (−26,8%) | 10,74 | 0,862 | −15,0% | 811 421 m³, 17,9% (12 sezioni) |
| `fittizio_4` (2ª onda) | 78,58 a 24,75 h → 59,82 a 22,42 h (−23,9%) | 6,52 | 0,925 | −9,2% | 610 510 m³, 11,6% (12 sezioni) |

  (dai `confronto_S6000.txt`; volume sfiorato sull'evento intero rispetto a quello entrato)
- **Fino a 3,5 km il colmo 1D segue il 2D entro circa 3 m³/s** (`fittizio_1`: 1D 70,0 m³/s in S1000 e
  67,3 da S1100 a S3500; 2D 69,8 in S1000, 64,7 da S2400 a S3500).
- **S2950 non sfiora più** (livello massimo 426,74 m, argine 427,35 m): con l'argine vecchio, a 426,21 m,
  da sola faceva uscire 191 000 m³ nel `fittizio_1`.
- **S3550**, argine sinistro a 425,11 m, è l'unica uscita importante a valle di 1,05 km: 132 000 /
  103 000 / 293 000 / 266 000 m³ (in S2700 escono al massimo 615 m³). Il colmo 1D scende da 67,3 a
  59,8 m³/s, mentre nel 2D proprio lì **risale** da 64,7 a 69,0 m³/s: l'acqua rientra. Nel 1D esce e
  non torna, quindi da 3,6 km in poi resta circa 9,5 m³/s sotto nel `fittizio_1` e fino a 22 m³/s nel
  `fittizio_3` (vedi "Sfioro del 1D a valle di 2,5 km").
- Le altre 10 sezioni che sfiorano sono tra 0,25 e 1,05 km (7 nel `fittizio_2`).
- Il ritardo del colmo dalla prima all'ultima sezione è di 165 / 60 / 75 / 165 min nel 2D e 29 / 30 /
  39 / 28 min nel 1D. Nel `fittizio_4` le due onde, separate a 14,5 h, hanno in uscita lo stesso colmo
  1D (59,82 m³/s a 7,47 e 22,42 h) e lo stesso ritardo (29 e 28 min); grafico 8 e `confronto_S6000.txt`
  cercano un solo colmo su tutta la simulazione, quindi per il `fittizio_4` vanno letti con attenzione.
- Con il prototipo del ponte P17 cambia poco (colmo in uscita 59,37 m³/s): vedi "Ponte P17".

### Tirante e portata nelle sezioni (grafici 12 e 13)

Tirante 1D − scalini 2D **a parità di portata**, media nel tempo sugli istanti 2D bagnati (50 m,
tabelle e riferimenti attuali; per confronto il 2D sta entro ±0,4 cm dagli scalini in tutte le sezioni):

| Sezione | `fittizio_1` | `fittizio_2` | `fittizio_3` | `fittizio_4` |
|---|---|---|---|---|
| S1000 | −0,7 cm | −0,4 cm | −1,5 cm | −0,8 cm |
| S2150 | +4,1 cm | +4,1 cm | +4,2 cm | +4,2 cm |
| S4000 | −2,7 cm | −2,7 cm | −2,8 cm | −2,9 cm |
| S6000 | +0,1 cm | +0,2 cm | +0,1 cm | +0,1 cm |

- S2150 con le tabelle vecchie stava a −0,6 / −1,1 cm. Nella stessa zona, al colmo, il livello 1D supera
  la quota massima delle tabelle (S2100 e S2150): non è stato verificato se le due cose sono legate.
- In S6000 con il Ks 33 all'uscita lo stesso scarto era +11 / +12 cm.
- **Allo stesso istante** in S1000 e S2150 1D e 2D coincidono quasi (`fittizio_1`: tirante massimo −4 e
  +6 cm, portata massima entro 0,5 m³/s). In S4000 e S6000 il 1D sta sotto al colmo (−23 e −14 cm nel
  `fittizio_1`), ma solo perché ha meno portata (59,8 contro 69,3-69,4 m³/s): è l'acqua sfiorata a S3550
  che nel 1D non rientra.
- Il tirante massimo in S6000 (1D − 2D) è −14 / −7 / −31 / −27 cm (con le tabelle vecchie da −14 a
  −38 cm); a 200 m (Ks 33, riferimenti vecchi) da −8 a +15 cm.

### Errore del tirante a parità di portata, sezione per sezione (grafico 14)

Nel grafico 13 lo scarto a parità di portata non è uguale in tutte le sezioni. Il grafico 14
(`output/S_50m/grafici/14_errore_tirante_sezioni.png`) mostra in quali sezioni il 1D sbaglia di più. Prende,
per ogni sezione, gli istanti 2D in cui 1D e 2D hanno la stessa portata entro l'1% e calcola lo scarto
quadratico medio del tirante 1D − 2D:
- restano 37-153 istanti per sezione, con portate da 5 a 83 m³/s, ma la maggior parte è vicina alla
  portata di base (prima e dopo la piena). Con le tabelle vecchie, con soglie del 2% o del 5% le sezioni
  peggiori erano le stesse (non ricontrollato con quelle attuali);
- in quasi tutte le sezioni l'errore è di 1-3 cm (mediana 1,6-1,9 cm, media 2,0-2,7 cm per scenario);
- l'errore è **locale e con lo stesso segno in quasi tutti gli scenari**, quindi viene dalle sezioni e
  non dall'evento. Le peggiori (media sugli scenari, differenza media tra parentesi):
  - **S3250-S3500**: S3500 9,1 cm (−2/−7 cm), S3350 8,4 (−4/−7), S3400 8,3 (tra −2 e +2), S3450 7,9
    (−1,5/−6), S3300 6,0, S3250 5,9 (−2,5/−5); nel `fittizio_3` S3500 arriva a 14,4 cm;
  - S5900 8,2 cm (1D più alto di circa 8 cm), S5950 7,2 (−7), S4800 5,9 (+6);
  - S2400 8,2 cm (−7/−8 cm);
  - poi S3550, S0150, S2450, S4750 e S5800, tra 4,6 e 4,9 cm;
- **S3250-S3500 è una zona nuova**: con le tabelle e i riferimenti vecchi stava a 2-3 cm. Il 1D è più
  basso, di più nei `fittizio_3` e 4. È il tratto subito a monte di S3550, dove il 1D sfiora 103-293 mila
  m³ e il 2D invece guadagna acqua. **La causa non è stata ancora analizzata**;
- **S2600-S3000 è migliorato molto**: in media da 6,3 a 2,8 cm (S2950 da 10,0 a 4,4, S2900 da 9,6 a 3,0,
  S2800 da 8,6 a 4,2). Pesavano lo sfioro di S2950 e la mesh vecchia più del ponte P17, che porta il tratto
  solo a 2,5 cm (vedi "Ponte P17");
- S2400 resta tra le peggiori, con il 1D 7-8 cm sotto in tutti gli scenari, anche con il ponte (8,0 cm);
- S5900 e S5950 sono nel tratto finale, dove il pelo libero 2D scende ripido per il richiamo dell'uscita
  del dominio 2D. Lì e in S4800 resta la spiegazione di "Causa 2" in "Livelli 1D e 2D a parità di
  portata": profilo 2D irregolare e Ks equivalente ricavato senza l'altezza cinetica;
- **Le migliori** (sotto 1 cm, differenza media entro ±0,8 cm): S6000 0,4 cm (ma lì il livello lo fissa la
  condizione di uscita, tarata sugli scalini), S5750 0,5, S4400 0,5, S3650 0,6, poi S2550, S5250, S0550,
  S5200, S5050 e S5000 a 0,7, S5400, S3700, S2000 e S0850 a 0,8, S0250 a 0,9;
- **Grafici 13_1 e 13_2**, in ogni `output/S_50m/fittizio_N/grafici/`, rifatti con le stesse sezioni
  di prima (S2400, S2800, S2900, S2950 e S3650, S4400, S5200, S5750). Nel `fittizio_1`, a parità di portata
  il 1D sta sotto gli scalini 2D di 9,6 cm in S2400 (scarto quadratico medio 14,7 cm), 4,0 in S2800, 3,0 in
  S2900 e 4,9 in S2950, mentre il 2D sta sugli scalini entro 0,3 cm (S2400 +2 cm). Al colmo il 1D in queste
  sezioni ha più portata del 2D (67,3 contro 64,7 m³/s) e un tirante 1-4 cm più basso (con le tabelle
  vecchie in S2950 era −39 cm).

### Ponte P17: condizione al contorno interna (prototipo, non nei sorgenti)

(Prototipo superato: da `c105d4c` i ponti sono nei sorgenti, con un altro schema; vedi "Ponti".)

**L'effetto del ponte non è catturato a priori dal 1D.** Vicino a S3000 c'è il ponte P17, che con le
portate di piena va in pressione. Nel 2D non è rappresentato con la sua geometria ma con una
**condizione al contorno interna**, in `../Test_Brenta/model_ns_50.json`:
- `LINKED`, `name: P17`, tipo `hqrelation_linked`: il dominio è tagliato tra le nodestring `P17_monte` e
  `P17_valle` (circa 10-16 m da S3000, la sezione 1D più vicina). La portata che esce da `P17_monte`
  dipende dal livello secondo la scala di deflusso `../Test_Brenta/hq_relations/hq_P17_dtm.csv`, e la
  stessa portata rientra da `P17_valle` (`froude_downstream`);
- scala: 1 m³/s → 424,30 m; 20 → 425,32; 40 → 425,93; 60 → 426,65; 80 → 426,95; 100 → 427,03 (13 punti,
  fino a 150 m³/s). A 125 m³/s la quota, 426,885, è più bassa che a 100. Fino ad `a929a75` la copia del
  progetto, `input/hq_relations/hq_P17_dtm.csv`, aveva 427,885 (le prove del prototipo in `output/S_50m_hq/` sono
  fatte con quella); ora è uguale al file del 2D. Le piene dei fittizi non arrivano a 100 m³/s;
- la scala vale per tutte le portate, non solo con il ponte in pressione;
- le tabelle di S2400-S2950 vengono dagli scalini 2D, quindi contengono già il rigurgito del ponte, ma
  solo come relazione livello-portata **locale**: nel 1D il livello di una sezione dipende da quello a
  valle e dall'attrito, e a valle non c'è niente che imponga la quota del ponte.

**Prototipo** (in una copia temporanea, sul codice di `5a4b1a0`; le modifiche sono in
`output/S_50m_hq/prototipo_ponte.diff` e **non sono applicate a `Source/`**). Descrizione completa in
`output/S_50m_hq/leggimi.txt`:
- il ponte sta sull'interfaccia tra S3000 (sezione 60, monte) e S3050 (sezione 61, valle);
- in S3000 il livello è quello della scala per la portata in arrivo (interfaccia S2950|S3000), risolto in
  modo implicito dentro il Newton al posto della continuità della cella; S3050 riceve la stessa portata e
  il suo livello viene dalla continuità con il tratto a valle; sull'interfaccia del ponte non si risolve
  la quantità di moto;
- alla scala è aggiunto il punto a portata nulla alla quota del talweg di S3000; oltre l'ultimo punto si
  estrapola con l'ultimo tratto; la cella di S3000 non entra nel bilancio di massa (poche decine di m³);
- è già generale: un file delle strutture (riga 28 del `settings.txt` del prototipo) con una riga per
  struttura, `nome,sezione_monte,scala_di_deflusso` (es. `P17,60,input/hq_relations/hq_P17_dtm.csv`).
  Con la riga 28 vuota il prototipo dà gli stessi file del codice ufficiale, byte per byte.

**Prove** (grafico 14, scarto quadratico medio medio su S2600-S3000 e sui quattro scenari):

| Prova | Cartella in `output/S_50m_hq/` | Senza ponte | Con il ponte |
|---|---|---|---|
| Tabelle, argine di S2950 e riferimenti vecchi | `fittizio_N/`, `grafici/` | 6,3 cm | 5,8 cm |
| Come sopra, argine destro di S2950 a 427,356 m (diagnostica) | `prova_senza_sfioro_S2950/` | 3,1 cm | 2,5 cm |
| Tabelle nuove, argine e riferimenti vecchi | `nuova_geometria/` | 6,8 cm | 5,9 cm |
| Tabelle, argine e riferimenti attuali | `riferimenti_nuovi/` | 2,77 cm | 2,46 cm |

Con la configurazione attuale (`riferimenti_nuovi/`, con il suo `14_confronto_ponte.png`):
- il ponte migliora di poco S2400-S2550 (3,66 → 3,51 cm), S2600-S2700, S2800-S2950 e S3000, ma peggiora
  S2750 (2,1 → 4,2 cm), S2850 e tutte le sezioni da S3050 a S3500 (in media 6,00 → 7,49 cm). Su tutto il
  tratto passa da 2,41 a 2,50 cm; S2400 resta a 8,0 cm;
- con il ponte il livello 1D in S2900-S3000 sta sopra il 2D (fino a +9 cm), senza ponte sotto (fino a −8 cm);
  la portata che arriva al ponte è entro 0,9 m³/s da quella del 2D in entrambi i casi;
- colmo in uscita 59,37 / 58,91 / 59,37 / 59,37 m³/s (circa 0,4 in meno); S2950 non sfiora (livello
  massimo 426,85 m), S2700 sfiora di più (2 800-27 800 m³ invece di 0-615) perché a monte il livello sale.

**Per ora il ponte non va nei sorgenti:** il miglioramento è piccolo e a valle peggiora, quindi lo scarto
che restava tra S2600 e S2950 dipendeva soprattutto da altro (argine di S2950, mesh vecchia). Da capire
perché peggiorano S2750 e S3050-S3500. Nel resto del Brenta ci saranno altri ponti e manufatti trattati così
nel 2D: il formato del file delle strutture del prototipo serve a questo.

### Scale di deflusso dei manufatti (`input/hq_relations/`)

Da `a929a75` ci sono le scale di altri manufatti del Brenta, oltre al P17. Da `c105d4c` le sei `hq_*` sono usate dai
ponti (vedi "Ponti"), che tolgono da soli i punti con quota non crescente e il BOM; `IN_PT_BORD.txt` e `SIFONE.txt` no.

| File | Contenuto | Note |
|---|---|---|
| `hq_P13_cervia_dtm.csv` | ponte P13 (Cervia), 431,61-435,01 m, 1-150 m³/s, 13 punti | a 150 m³/s quota più bassa che a 125 |
| `hq_P17_dtm.csv` | ponte P17, 424,30-427,89 m, 1-150 m³/s, 13 punti | a 125 m³/s quota più bassa che a 100; la prima riga inizia con un BOM UTF-8 |
| `hq_P20_dtm.csv` | ponte P20, 418,51-422,71 m, 1-150 m³/s, 13 punti | salto di quasi 2 m tra 30 e 40 m³/s |
| `hq_P27_dtm.csv` | ponte P27, 410,83-414,73 m, 1-150 m³/s, 13 punti | salto di 1 m tra 60 e 70 m³/s |
| `hq_P_bordignon_Press.csv` | ponte Bordignon (in pressione), 380,60-383,69 m, 1-150 m³/s, 14 punti | a 150 m³/s quota più bassa che a 125 |
| `hq_Pfilippini.csv` | ponte Filippini, 238,79-244,22 m, 5-600 m³/s, 29 punti | salto di 1,5 m tra 350 e 375 m³/s |
| `IN_PT_BORD.txt` | `quota, portata` separate da virgola e spazio, 380,96-385,07 m, 0-157 m³/s, 15 righe | righe non in ordine (la terza ha quota più bassa della seconda) e portata che cala tra 383,11 e 383,44 m; probabilmente l'ingresso del ponte Bordignon |
| `SIFONE.txt` | `quota portata` separate da tabulazione, 385,5-389 m, 0-4,30 m³/s, 11 righe | portata costante a 4,30 m³/s oltre 386,9 m |

Prima di usarle come condizione al contorno interna vanno sistemati: i tratti non monotoni (il prototipo del P17 vuole
quote crescenti con la portata), il BOM del P17 e i due `.txt`, che hanno formato e ordine delle colonne diversi dai `.csv`.

### Livelli 1D e 2D a parità di portata (questione chiusa)

Le tabelle vengono dal 2D, quindi ci si aspetterebbe che a parità di portata il 1D dia gli stessi livelli
del 2D. Con il Ks 33 all'uscita, nel grafico 12 non succedeva neanche sotto i 40 m³/s, dove non c'è
esondazione e le portate coincidono. Analisi fatta su copie temporanee. **Conclusione:** lo scarto
grande veniva dalla condizione di valle, ora corretta; quello che resta nel tratto è di 1-2 cm in
media e dipende dal Ks equivalente delle tabelle, non da β. Tutta l'analisi è fatta con le tabelle e i
riferimenti precedenti a `23c5d31` (mesh vecchia): le conclusioni restano, i numeri non sono stati rifatti.

**Prima di tutto: confrontare a parità di portata, non allo stesso istante.** Sul ramo crescente il
1D arriva prima del 2D (laminazione e ritardo minori), quindi allo stesso istante è più alto anche se la
sua relazione livello-portata fosse esatta. Parte di ciò che si vede nel grafico 12 è solo questo
sfasamento.

**Verifica 1: piena dei fittizi**, istanti con portata 2D tra 5 e 40 m³/s (`fittizio_1`), in ogni sezione:
- livello della piena 2D − livello degli scalini 2D alla stessa portata: a 50 m in media 0,5 cm.
  **Il 2D è coerente con le tabelle** e non c'è effetto del moto vario (isteresi);
- livello 1D − livello degli scalini alla portata 1D: in media 1,7 cm nelle sezioni interne, ma
  **+9 cm in S6000** (+8 cm sul 2D). Lo scarto nasce nell'ultima sezione;
- a 200 m lo scarto medio tra 1D e 2D è di 3 cm, ma in parte viene dal riferimento: le tabelle a
  200 m sono costruite dagli scalini di `ns_channel`, mentre la piena di riferimento viene da `ns_50`, e le
  due simulazioni 2D non danno la stessa relazione livello-portata (fino a 11 cm in S4200 e S0800).

**Verifica 2: moto permanente.** Il 1D è stato portato all'equilibrio con portata costante di 20 e
40 m³/s (fase di riempimento) e il profilo è stato confrontato con gli scalini 2D alla stessa portata:

| Prova | Tirante in S6000 | Scarto medio sul tratto | Scarto massimo |
|---|---|---|---|
| 50 m, Ks 33 | +10 / +13 cm | 1,8-2,0 cm | +15 / +18 cm (S5900) |
| 50 m, Ks d'uscita tarato (40,2 / 39,4) | 0 | 1,8 cm | +9 / +10 cm (S5900) |
| 50 m, uscita dalla tabella (attuale) | 0 / 0 cm | 1,75 / 1,84 cm | +9 / +10 cm (S5900) |
| 50 m, uscita dalla tabella e β dal 2D | 0 / 0 cm | 1,69 / 1,71 cm | +9 cm (S5900) |
| 200 m, Ks 33 | 0 / +1 cm | 1,7 cm | −5 / −7 cm |

La condizione di valle attuale dà lo stesso profilo del Ks d'uscita tarato a mano, ma la taratura
viene dalla tabella.

**Causa 1: la condizione di uscita (lo scarto in S6000).**
- Nell'ultima sezione il livello non lo decide la tabella ma la portata di moto uniforme
  `Q = A·Ks·√i·Rh^(2/3)`, con il Ks di `settings.txt` (33) e la pendenza media del fondo (0,00213).
- Nel 2D, verso la fine del tratto, il pelo libero scende molto più ripido: tra S5950 e S6000 cala di
  26 cm in 50 m, cioè circa 0,005. Probabilmente è il richiamo dell'uscita del dominio 2D.
- Con Ks 33 e 0,00213 il 1D dava quindi tiranti troppo alti: a 50 m 8-13 cm tra 10 e 40 m³/s.
- Il Ks d'uscita che riproduce il livello 2D in S6000 è circa 39,5 a 50 m, quasi costante da 15 a
  80 m³/s. A 200 m è 32,7-33,9: lì Ks 33 è giusto per caso, e per questo il problema non si vedeva.
- L'effetto risale per qualche centinaio di metri: con il Ks tarato lo scarto medio sugli ultimi 2 km
  scende da 2,0-2,3 a 1,8-1,9 cm.
- **Corretta:** ora la portata in uscita usa il `jden` dell'ultima tabella, ricavato con la pendenza
  d'uscita (Ks circa 39,5): vedi "Condizione al contorno di valle". In S6000 il 1D sta sulla scala di
  deflusso degli scalini 2D (+0,1 / +0,2 cm nei fittizi) e il Ks di `settings.txt` non serve più (la riga è stata tolta).

**Causa 2: il Ks equivalente delle tabelle (lo scarto che resta nel tratto, 1-2 cm in media).**
- `calcolo_tabelle_daBM` ricava il Ks dalla pendenza del pelo libero calcolata tra le due sezioni
  vicine, a monte e a valle, e trascura la variazione dell'altezza cinetica `u²/2g`.
- Il 1D invece mette l'attrito sull'interfaccia, con `jden` della cella a monte (upwind), e risolve
  anche il termine convettivo. A moto permanente impone quindi tra due sezioni un dislivello che non
  coincide con quello del 2D da cui è stato ricavato il Ks.
- A 50 m `u²/2g` cambia in media di 2 cm tra sezioni vicine, fino a 8,5 cm.
- Il profilo 2D del livello medio sulla linea di sezione (`Mean wse`) è irregolare: tra S5850 e S5900
  cala di 39 cm, tra S5900 e S5950 risale di 1 cm.
- A moto permanente il 1D non può far risalire il pelo libero con il solo attrito, e in questi punti
  sbaglia di 5-10 cm (S5900, S2400, S2950). Gli errori non si sommano lungo il tratto: in media si
  compensano.
- Per ridurlo servirebbe ricavare il Ks dalla pendenza dell'energia (pelo libero più `u²/2g`), oppure
  tarare `jden` direttamente sullo schema discreto del 1D. Prima andrebbero rese più regolari le
  sezioni in cui il profilo 2D non è monotono. Per ora non si fa: 1-2 cm sono accettabili.

**Ipotesi 3 (scartata): β = 1.** Le tabelle usavano β = 1 per ipotesi. β è stato calcolato dal 2D come
nel metodo di Engelund (vedi "Costruzione delle tabelle"): vale in mediana 1,14, tra 1,0 e 1,7 sopra
5 m³/s, e cambia molto tra sezioni vicine (1,05-1,4).
- A moto permanente lo scarto medio cala solo di 0,5-1,4 mm (tabella sopra); localmente il livello
  si sposta di ±2-3 cm (S3350-S3400, S3750), in un verso o nell'altro, e in media si compensa.
- Nei fittizi (`output/S_50m_beta/`, fatti con il Ks 33 all'uscita e confrontati con i run di allora):
  colmo in S6000 +0,2-0,3 m³/s, NSE +0,001-0,005, sfioro −1%, livelli spostati in media di 0,5 cm
  (al massimo −4 cm in S0050 e +3,6 cm in S3350). Grafici di confronto in
  `output/S_50m_beta/confronto_beta/fittizio_N.png`.
- **Si resta con β = 1.** Le tabelle con β sono in `input/geometria/Test_Brenta/S_50m_beta/` (già con
  la condizione di valle attuale), le simulazioni in `output/S_50m_beta/` no.

### Rientro dell'acqua nel 2D

Nel 2D in alcune sezioni la portata cresce rispetto alla sezione subito a monte: l'acqua uscita più a
monte rientra. Analisi delle portate `reference/ns_50_fittizio_*_discharge.csv`, ogni 50 m. Una sezione
è segnata quando cresce il colmo (più di 0,3 m³/s) o il volume transitato in tutto l'evento (più dello
0,3% del volume entrato).

Il segno più sicuro è una crescita **mentre la piena sta ancora salendo** (portata da monte in
aumento). In quella fase il tratto si riempie e trattiene acqua, quindi senza ingressi laterali la
portata cala andando verso valle: se cresce, l'acqua arriva dal lato. Quando la piena cala, invece, il
tratto restituisce l'acqua immagazzinata e la portata cresce verso valle anche senza rientro.

Tabella rifatta con i riferimenti nuovi; la colonna "Note" (crescita con la piena in salita) e le quote
di rientro più sotto vengono dall'analisi fatta con i riferimenti vecchi e non sono state ricontrollate:

| Sezioni | Crescita del colmo [m³/s] | Scenari | Note |
|---|---|---|---|
| S0400 | +1,1 / +1,8 | tutti | anche con la piena in salita; dopo le uscite di S0150-S0350 |
| S0950 (e S1100) | +0,4 / +0,8 | tutti (S1100 non nel `fittizio_2`) | |
| S1600-S1700 | fino a +4,0 (S1700) | tutti (S1600 non nel `fittizio_2`) | anche con la piena in salita; dopo le uscite di S1000-S1400 |
| S3550 (e S3600) | +3,9 / +5,0 | 1, 3, 4 | fino a 142 000 m³; nel `fittizio_2` S3550 perde un po' d'acqua (1 060 m³) |
| S2650-S2700, S3700-S3750, S4000 | fino a +1,9 | 3, 4 (S2650 solo nel 3) | |
| **S4150** | +6,2 / +6,9 | 3, 4 | il rientro maggiore, fino a 159 000 m³ |
| S4200-S4700, S5650-S5700 | fino a +2,3 | 3, 4 | |

In S6000 transita il 93,4 / 93,8 / 95,3 / 96,4% del volume entrato. Con la mesh vecchia c'era anche S3000
(+1,4 / +1,6 m³/s: il 2D perdeva 25-66 mila m³ in S2950 e li recuperava 50 m dopo); con la mesh nuova
S2950 e S3000 cambiano il volume di meno di 400 m³, quindi era un effetto delle nodestring vecchie.
Con i riferimenti vecchi rientrava circa metà dell'acqua persa nel `fittizio_1` (175 000 m³ su 356 000) e
circa l'80% nel `fittizio_3` (879 000 su 1 093 000).

Due avvertenze:
- le portate 2D sono misurate su linee di sezione: un aumento può anche voler dire che l'acqua ha
  aggirato la sezione precedente passando per la piana. Per il 1D è comunque acqua che esce e torna;
- l'abbinamento tra uscite e rientri è dedotto dalla vicinanza delle sezioni, non tracciato.

### Sfioro del 1D a valle di 2,5 km: esce dove nel 2D rientra

Nei grafici 8 a 50 m l'andamento del colmo lungo il tratto è buono nei primi 3,5 km, anche se le singole
uscite non coincidono. Più a valle il 1D perde acqua in un punto in cui il 2D la guadagna. Analisi fatta sui
risultati salvati e sugli scalini 2D, senza simulazioni e senza toccare i sorgenti.

**S2950 (risolto).** Con l'argine destro a 426,21 m sfiorava da sola 191 000 m³ nel `fittizio_1` (fino a
398 000 nel `fittizio_3`), mentre il 2D lì perdeva 25-66 mila m³ e li recuperava 50 m dopo in S3000. Il
punto in `bankpoints.csv` aveva `dist_cp` = 2,78 m, il più piccolo dei 240 punti, ed era 1,1-1,2 m più
basso dei vicini (S2900 427,27 m, S3000 427,44 m). In `23c5d31` l'argine è stato portato a 427,3546 m e la
mesh 2D è stata rifatta: ora S2950 non sfiora più, e nel 2D nuovo la perdita e il recupero tra S2950 e
S3000 non ci sono più.

**S3550, argine sinistro (425,11 m): tra 2,5 e 4,0 km è l'unica sezione che sfiora davvero** (segnata nel
grafico 8; S2700 fa uscire al massimo 615 m³):

| Scenario | 1D: sfiorato in S3550 | 2D in S3550 (volume rispetto a S3500) |
|---|---|---|
| `fittizio_1` | 131 944 m³ | **+49 960 m³** |
| `fittizio_2` | 103 016 m³ | −1 060 m³ |
| `fittizio_3` | 293 020 m³ | **+142 375 m³** |
| `fittizio_4` | 265 608 m³ | **+128 313 m³** |

- `dist_cp` normale (11,1 m), circa 0,9 m più basso dei vicini (S3500 426,00 m, S3600 425,99 m),
  nodestring larga come le altre. È un varco vero, ma nel 2D è un punto in cui l'acqua della piana
  **rientra**: il livello sopra la quota dell'argine non basta a dire che l'acqua esce.
- Subito a monte, in S3250-S3500, il grafico 14 ha ora il 1D 2-7 cm sotto il 2D a parità di portata
  (vedi "Errore del tirante"): non è stato verificato se dipende da questo sfioro.

**A moto permanente (scalini 2D vecchi, prima di `23c5d31`, con l'argine di S2950 a 426,21 m)** la
formula di sfioro del 1D, applicata ai livelli del 2D e agli argini di `bankpoints.csv`, a confronto con la
perdita netta del 2D (portata a monte meno portata a valle del tratto, m³/s; negativo = il 2D guadagna).
Non è stata rifatta con gli scalini nuovi:

| Portata in S0050 | 0-2,5 km: 2D / formula | 2,5-4,0 km: 2D / formula | 4,0-6,0 km: 2D / formula |
|---|---|---|---|
| 65 | +3,2 / 1,8 | −1,5 / 53 | −1,1 / 0 |
| 75 | +9,9 / 14,0 | −5,3 / 77 | −4,4 / 3,8 |
| 85 | +18,9 / 35,9 | −9,2 / 95 | −7,6 / 47 |
| 100 | +33,2 / 78,1 | −17,9 / 134 | −6,8 / 225 |

- I valori della formula non sono una previsione del 1D (lì lo sfioro abbassa portata e livello a valle):
  misurano quanto la formula è incoerente con i livelli che il 2D ha davvero.
- Nei primi 2,5 km la formula è dell'ordine giusto fino a circa 75 m³/s, poi dà circa il doppio.
- Tra 2,5 e 4,0 km sbaglia segno: dà già 13 m³/s a 50 m³/s e 38 a 60, mentre il 2D non perde niente.
  In S3550 il 2D guadagna fino a 3,6 m³/s, e meno quando il livello sale ancora (curva non monotona).
- **Oltre 4 km il 1D oggi non sfiora solo perché ha meno portata** (circa 60 m³/s). Se l'acqua rientrasse,
  comincerebbero a sfiorare S4150 (dove il 2D guadagna fino a 8,8 m³/s), S4300-S4650, S4850, S5150, S5300,
  S5600 e S5650. Il problema è quindi generale, non di due sezioni.
- Non è stato verificato che ogni scalino del 2D sia arrivato a regime.

**Perché:** lo sfioro libero con una quota per argine per sezione non sa che cosa c'è dall'altra parte.
Dove la piana è già allagata dall'acqua uscita più a monte, un punto basso dell'argine è un punto di
rientro o di scambio rigurgitato, non di uscita. In più la quota è un solo punto del DTM applicato a
tutti i 50 m della cella.

**Possibili soluzioni senza alzare gli argini** (niente è deciso, i sorgenti non sono stati toccati):
1. **S2950: correggere il dato** (fatto in `23c5d31`, vedi sopra): una correzione del dato, non un argine
   alzato a mano.
2. **Scambio laterale ricavato dagli scalini 2D**, al posto della formula e di `bankpoints.csv`: per ogni
   sezione una colonna in più nella tabella, `Q_lat(η)` con segno (portata della sezione a monte meno
   quella della sezione, a moto permanente), interpolata come le altre grandezze. Stessa logica di `jden`
   e β, nessun parametro nuovo, segno giusto, e a moto permanente riproduce le portate del 2D lungo il
   tratto. Limiti: il rientro è legato al livello locale e non al volume davvero uscito (in una piena
   breve torna troppo e troppo presto: nel `fittizio_1` rientra circa metà, nel `fittizio_3` l'80%);
   curve non monotone; eredita gli artefatti delle linee di sezione (con la mesh vecchia S2950 e S3000).
3. **Sfioro nei due versi con un serbatoio virtuale per la piana:** lo scambio dipende dal livello del
   fiume e da quello della piana (sfioro rigurgitato, e inverso quando la piana è più alta). I punti
   bassi a valle diventano da soli punti di rientro. È lo schema (3) del punto "Rientro dell'acqua
   sfiorata" in "Problemi aperti"; serve una curva volume-livello per ogni zona di piana, che si può
   ricavare dal DTM o dal 2D.
4. **Unione di 2 e 3:** uscite dalla tabella 2D (solo la parte positiva), rientri dai serbatoi. Tiene
   conto del volume uscito e non richiede la geometria della piana per le uscite.
5. **Profilo della cresta lungo l'argine** tra una sezione e l'altra invece di un punto: corregge la
   quantità dove il varco è stretto, non il segno.
6. **Nodestring prolungate nella piana attiva** (punto "Definizione delle nodestring del 2D").

Scartata perché equivale ad alzare l'argine: una maschera che spegne lo sfioro nelle sezioni indicate.

## Costruzione delle tabelle (`calcolo_tabelle_daBM`)

**Da `9a39823` lo script non è più nel repository**: la costruzione delle tabelle è diventata un processo
indipendente, fuori da questa cartella, e sono stati tolti anche i suoi input (scalini 2D `S_0050_6000_q2`,
`_q5`, `S_0200_6000`, mesh, `.h5`). Qui restano le tabelle che ha prodotto, in `input/geometria/Test_Brenta/`.
La descrizione che segue è quella dello script com'era nel repository fino a `7aa0017`.

`julia --project=. calcolo_tabelle_daBM/src/main.jl` dalla cartella del progetto. Lavora solo sul caso
a 50 m (prefisso `ns_50_scalini_`, 120 sezioni S0050-S6000). Le costanti in testa al file scelgono gli
scalini (`InputFolder`) e dove scrivere (`OutputFolder`, `ModelFolder`):

| Scalini 2D | Cartella di input | Tabelle | Stato |
|---|---|---|---|
| a circa 5 m³/s (1, 5, 10 … 99,9; 22 livelli) | `input/S_0050_6000_q5/` | `input/geometria/Test_Brenta/S_50m/` (e `S_50m_beta/`) | quelle dei risultati salvati |
| a 2 m³/s (0, 1, 2, 4 … 99,9; 52 livelli) | `input/S_0050_6000_q2/` | `input/geometria/Test_Brenta/S_50m_q2/`, output in `calcolo_tabelle_daBM/output/S_50m_q2/` | **configurazione attuale dello script**, con ΔQ |

- Le due cartelle hanno la stessa mesh, gli stessi argini e le stesse ascisse; il `.h5` degli scalini a 2 m³/s
  (133 MB) è in Git LFS. La vecchia `input/S_0050_6000/` non esiste più: `strumenti/confronto_valle.jl` (scala di
  deflusso degli scalini nei grafici 12-13) usa `_q2` se la riga 1 di `settings.txt` è su `S_50m_q2`, altrimenti `_q5`.
- L'interruttore `β_dal_2D` sceglie β (1 o dal 2D); oggi entrambi i casi scrivono in `S_50m_q2`: per rifare
  `S_50m_beta` vanno cambiate le cartelle.
- **ΔQ** (`discharge_difference`): Q della sezione − Q della sezione precedente allo stesso scalino, dai dati 2D
  originali; 0 nella prima sezione e dove una delle due è asciutta; ΔQ_s è la pendenza rispetto alla quota.
  Nelle tabelle q2 la mediana di |ΔQ| è 0,002 m³/s; uscite fino a −6,6 m³/s (S0500), rientri fino a +8,8 (S4150),
  +5,8 (S5700), +5,0 (S1700); le uscite e i rientri coincidono con quelli di "Rientro dell'acqua nel 2D".
- Scalini a 2 m³/s: il primo scalino (1 m³/s) non è a regime a valle del ponte P17 (da S3050 a S6000 passano
  0,66 m³/s); 32 righe con portata che cala salendo di livello (S3550-S3750, S1500, S5650); in S0050 scartate 8
  righe sopra 79 m³/s (livello che scende). Pendenza di S5950 alla prima riga bagnata corretta come prima.

- `tabella_sezioni.csv` e `localslope_xcoord.csv` sono scritti sia nell'output dello script sia negli
  input del modello (`ModelFolder`), quindi sono sempre uguali: non vanno più copiati a mano.
- **Dati 2D attuali (da `23c5d31`):** mesh `test_brenta_ns_50_computational-mesh.2dm`, risultati
  `ns_50_scalini_results.h5` e file delle 120 sezioni rifatti con la mesh e le nodestring nuove;
  `sections_dx.csv` è diventato `centerpoints.csv` (stesso contenuto); in `bankpoints.csv` l'argine destro
  di S2950 è passato da 426,207 a 427,3546 m (vedi "Sfioro del 1D a valle di 2,5 km"). Tabelle e geometria
  in `input/geometria/Test_Brenta/S_50m/` sono state rifatte con questi dati; quelle di `S_50m_beta/` no
  (mesh vecchia).
- **Controllo dei file all'avvio:** se manca un file di input (`centerpoints.csv`, `bankpoints.csv`,
  i file delle sezioni e, con β dal 2D, mesh e risultati 2D) lo script li elenca tutti in rosso e si ferma.
- Il caso a 200 m (`input/S_0200_6000/`, prefisso `ns_channel_`) non è più configurato nello script:
  le sue tabelle in `input/geometria/Test_Brenta/S_200m/` sono quelle vecchie (vedi "Condizione al
  contorno di valle").
- La cartella di input contiene i file delle sezioni, `centerpoints.csv` (nome e ascissa),
  `bankpoints.csv` (quote degli argini) e, per β, la mesh `test_brenta_ns_50_computational-mesh.2dm`
  e i risultati `ns_50_scalini_results.h5` del 2D a scalini. Le sezioni BC e P17 non sono usate.
- I file a 50 m non hanno la colonna `t [s]`: il controllo che le sezioni abbiano gli stessi scalini
  usa il numero di righe, più il tempo quando c'è.
- In output: una cartella per sezione (`tabella.csv` e grafici, riscritti solo se la tabella cambia;
  `beta.svg` solo con β dal 2D), `tabella_sezioni.csv` e `localslope_xcoord.csv`.
- **Ultima sezione:** Ks e `jden` sono ricavati con la pendenza d'uscita del modello (`local_slope`
  dell'ultima sezione, pendenza media del fondo 0,00213) invece che con la pendenza del pelo libero
  (in S6000 tra 0,0014 e 0,0075, molto ripida per il richiamo dell'uscita del dominio 2D). Così il
  modello in uscita riproduce le portate degli scalini 2D. Il Ks che ne esce è circa 39,5 tra 15 e 80
  m³/s (7 nella riga asciutta ricostruita, 19 a 0,85 m³/s; nessun avviso). Nella tabella della sezione
  la colonna `iWSE` riporta quella pendenza.

**β dal modello 2D** (`beta_2D`, solo con `β_dal_2D = true`), come nel metodo di Engelund
(`β = Ω/Q² ∫ u² Y dy`) ma con le velocità del 2D:
- dalla mesh si leggono nodi, triangoli e nodestring; ogni nodestring segue i lati della mesh
  (3-12 lati per sezione, lunghi 2-5 m, solo il canale principale);
- per ogni lato si prende il triangolo **a monte** (dalla parte indicata da `upstream_direction` nella
  configurazione del 2D, `right` per tutte le sezioni); tirante Y = quota del pelo libero − fondo
  dell'elemento, portata normale `qn = q·n`, larghezza ΔL = lunghezza del lato. Elementi con tirante
  non oltre il minimo del 2D (0,05 m) esclusi;
- `Ω = Σ Y ΔL`, `Q = Σ qn ΔL`, `β = Ω·Σ(qn²/Y·ΔL)/Q²`. Ω coincide con l'area dei file delle sezioni (scarti
  sotto 1,4·10⁻⁴, arrotondamenti di BASEMENT): BASEMENT usa gli stessi elementi. Q no (in mediana il 2%
  in più, in S5900 il 12-30%), perché BASEMENT la calcola dai flussi sui lati: si usa la Q degli
  elementi, così β ≥ 1 e vale 1 con velocità uniforme;
- controlli bloccanti: la mesh deve corrispondere ai risultati, le righe dei file delle sezioni alle
  uscite dell'`.h5`, l'area degli elementi a quella delle sezioni. Avvisi: portata degli elementi oltre
  il 10% da quella della sezione (47, quasi tutti sotto 5 m³/s, e S5900), β fuori da 1-1,5 (12, quasi
  tutti a circa 1 m³/s; sopra 1,5 a 5-10 m³/s solo S3550, S3800, S4500, S5900);
- righe asciutte ricostruite con il β del primo livello bagnato;
- risultato: β mediano 1,14, fino a 4,2 nella prima riga bagnata (circa 1 m³/s). Il pacchetto `HDF5`
  è nell'ambiente del progetto. L'effetto sul modello è trascurabile (vedi "Ipotesi 3" in "Livelli 1D
  e 2D a parità di portata").
- **Correzioni automatiche**, segnalate tra gli avvisi a fine esecuzione (a 200 m non intervengono e
  i risultati sono identici a prima):
  - una pendenza del pelo libero nulla o negativa viene sostituita con quella del livello bagnato
    successivo della stessa sezione (a 50 m solo S5950 a 0,86 m³/s: −3,2·10⁻⁵ → 1,2·10⁻⁴); altrimenti
    Ks e `jden` sarebbero NaN e la ricostruzione delle righe asciutte fallirebbe;
  - le righe con livello non superiore al massimo dei precedenti vengono scartate, perché il modello
    vuole quote crescenti (a 50 m le ultime due di S0050, a 94,8 e 99,9 m³/s, dove il livello scende).

**Geometria a 50 m** (`input/geometria/Test_Brenta/S_50m/`, 22 livelli per sezione, 20 in S0050):
- nessun NaN e valori positivi; Ks mediano 20,3 (20,4 con la mesh vecchia, 20,9 a 200 m), con il 3% dei
  valori fuori da 10-50; resta 139 nell'ultima riga di S0100. Ks d'uscita in S6000 circa 39,5 tra 15 e
  80 m³/s, come prima;
- rispetto alla mesh vecchia le ascisse sono le stesse, il talweg cambia fino a 20 cm e degli argini
  cambia solo S2950;
- **pendenze del fondo molto più irregolari che a 200 m**: 24 sezioni in contropendenza e 5 con
  |pendenza| sotto 2·10⁻⁴, fino a 3·10⁻⁵ in S2850 (con la mesh vecchia 23, 6 e 7·10⁻⁶ in S1800; l'ultima
  sezione usa sempre la pendenza media, −0,00213, che è anche quella della condizione di uscita). Lo stato
  iniziale usa il moto uniforme con `|local_slope|`: con la mesh vecchia a 5,07 m³/s il tirante superava
  1,5 m in 7 sezioni (massimo 1,32 m a 200 m) e in S1800 il livello andava oltre la tabella (non
  ricontrollato). Negli scenari fittizi il riempimento lo ha comunque assestato senza problemi (2,5 h);
  per portate iniziali diverse resta da valutare una pendenza più regolare per lo stato iniziale.

## Problemi aperti e prossimi passi possibili

- **Esondazione, il punto principale per avvicinare il 1D al riferimento.** Includere le golene nelle
  tabelle sarebbe la strategia migliore, ma non è banale, soprattutto dove l'acqua in golena arriva da
  monte invece di uscire in quella sezione. Si procede quindi, un passo alla volta, con una **portata
  laterale** (vedi "Scambio laterale con la piana"). I dati 2D di riferimento non sono ancora definitivi: per
  ora interessa l'effetto del termine, non far combaciare gli idrogrammi. La corrispondenza dei
  livelli a parità di portata è invece considerata **chiusa** (vedi "Livelli 1D e 2D a parità di portata").
- **Brenta completo:** colmo 1D sopra il 2D di circa 7 m³/s verso valle e piena in anticipo; tabelle con Ks = 30
  costante (da tarare o sostituire con un Ks per sezione senza salti); strumenti di `strumenti/` non adattati al ramo e
  ai riferimenti del Brenta completo; script dei grafici di `output/vaia/grafici` fuori dal repository.
- **Ponti:** caduta di imbocco del 2D non riprodotta nella sezione di monte (vedi "Ponti"); nessun ponte nel ramo;
  la scala di P20 ha un salto di quasi 2 m tra 30 e 40 m³/s.
- **Upwind:** oggi area media in simulazione e attrito upwind (vedi "Il metodo numerico"); l'instabilità con area e
  attrito upwind insieme su veli sottili e tratti lunghi resta non risolta.
- **Stato iniziale vicino all'equilibrio** nei tratti non prismatici: profilo di moto permanente,
  o almeno la pendenza tra i talweg al posto di `local_slope`.
- **Criterio di arresto del riempimento:** la tolleranza assoluta 0,01 m³/s su `|q − qn|` è poco
  adatta alle portate molto basse; `T_assestamento`, `T_fermo` e `tol_fermo` sono provati solo su
  Test_Brenta (6 km) e rettangolare (30 km).
- **Scambio dalla tabella con il serbatoio della piana** (fatto, con il rilascio lento e il serbatoio attivo; vedi
  "Scambio laterale con la piana"): restano il ramo calante che scende ancora 14 min prima del 2D, il serbatoio unico per tutto il
  tratto e la mancanza di una piena di verifica indipendente. I ragionamenti qui sotto sono quelli che hanno portato a questa soluzione.
- **Rientro dell'acqua sfiorata.** Nel 2D l'acqua uscita rientra più a valle (vedi
  "Rientro dell'acqua nel 2D"); nel 1D esce e non torna, ed è ormai la causa principale dello scarto
  con il 2D (da 3,6 km in poi il 1D ha 4-22 m³/s in meno; a valle di 3 km i livelli sono in media 2-13 cm
  più bassi). L'idea è includerlo **senza
  modellare la piana alluvionale**. Ragionamenti fatti finora, niente è deciso:
  - il meccanismo per far rientrare l'acqua c'è già: come gli affluenti, una portata laterale entrante
    nella sola continuità (`rhs += dt/dx·Q`), senza quantità di moto;
  - servono tre cose per ogni uscita: **dove** rientra (sezione o gruppo di sezioni a valle), **quanto**
    (frazione del volume uscito: nel 2D circa metà nel `fittizio_1`, 80% nel `fittizio_3`; il resto va
    perso altrove) e **quando** (ritardo);
  - possibili schemi, dal più semplice: (1) rientro con ritardo puro, `Q_r(t) = α·Q_lat(t − τ)`;
    (2) un **serbatoio virtuale** per ogni zona di uscita (solo un volume, senza geometria della piana)
    che si svuota verso la sezione di rientro come serbatoio lineare, `Q_r = V/T`; (3) come il (2) ma
    con lo svuotamento che dipende dal livello del fiume nella sezione di rientro (sfioro inverso, con
    la stessa formula dello sfioro), così l'acqua torna solo quando il fiume si abbassa;
  - nel 2D ci sono due comportamenti diversi: rientri a breve distanza già con la piena in salita
    (S0400, S1600-S1700, cioè ritardo piccolo e poco accumulo) e il grande rientro di S4150 nei
    `fittizio_3` e 4, che arriva solo dopo che le aree esondate si sono riempite (serve un accumulo).
    Lo schema (1) basterebbe per i primi, per il secondo serve almeno il (2) o il (3);
  - parametri (α, τ, T, abbinamento uscita-rientro) da ricavare dalle portate 2D sezione per sezione
    (volumi persi e recuperati, istanti), oggi abbinati solo per vicinanza; il bilancio di massa del
    riempimento e della simulazione dovrà includere i volumi nei serbatoi;
  - il caso S2950 → S3000 (con la mesh vecchia il 2D perdeva 25-66 mila m³ e li recuperava 50 m dopo) era
    acqua che aggirava la linea di sezione: con la mesh nuova non c'è più.
- **Definizione delle nodestring del 2D.** Oggi ogni nodestring va da sponda a sponda del solo canale
  principale (15-25 m, 3-12 lati di mesh): tabelle, Ks e portate 2D di riferimento descrivono solo il
  canale, e per il 1D tutto ciò che supera gli argini è acqua uscita. L'alternativa è **prolungare la
  nodestring nella piana fino a dove la pendenza del terreno cambia e l'acqua sceglie una direzione
  anziché l'altra** (uno spartiacque locale): la parte di piana che scorre verso valle insieme al fiume
  farebbe parte della sezione, quella oltre lo spartiacque sarebbe davvero persa. Ragionamenti:
  - pro: l'acqua che aggira una sezione e rientra subito (come S2950 → S3000 con la mesh vecchia) diventerebbe portata
    della sezione, non uscita più rientro; le tabelle includerebbero la golena attiva (sezione
    composta) e una parte del rientro sarebbe compresa senza modellare la piana; lo sfioro resterebbe
    solo dove l'acqua se ne va davvero;
  - contro e dubbi: serve rifare la simulazione 2D a scalini (e i riferimenti dei fittizi) con le nuove
    nodestring; il punto in cui fermarle va definito con un criterio (DTM, linee di displuvio,
    direzione delle velocità 2D agli scalini) e può cambiare con la portata; le nodestring non devono
    incrociarsi e devono restare circa perpendicolari al moto; nelle sezioni composte il Ks
    equivalente è più variabile, β diventa più importante (canale e golena hanno velocità molto
    diverse: il calcolo di β dal 2D è già pronto) e l'ipotesi di pelo libero orizzontale lungo la
    sezione regge meno; quote di sfioro (argini) e tabelle andrebbero ridefinite agli estremi nuovi;
  - una via di mezzo: prolungare solo le nodestring dove il 2D mostra aggiramenti e rientri a breve
    distanza.
- **Errore del tirante in S3250-S3500** (grafico 14): 6-9 cm, 1D più basso, comparso con le tabelle e i
  riferimenti nuovi (prima 2-3 cm) e peggiore con il ponte. Causa da capire: è subito a monte dello
  sfioro di S3550.
- **Sfioro dove nel 2D l'acqua rientra.** Lo sfioro libero con una quota per argine fa uscire acqua da
  S3550 (132 000 m³ nel `fittizio_1`), dove il 2D ne guadagna, e farebbe lo stesso oltre 4 km con più
  portata. Il punto d'argine di S2950 è stato corretto; per il resto serve uno scambio laterale che
  conosca la piana (tabella dagli scalini 2D, sfioro nei due versi con serbatoio virtuale, o entrambi),
  senza alzare gli argini a mano. Vedi "Sfioro del 1D a valle di 2,5 km: esce dove nel 2D rientra".
- **Affluenti e scambio con la piana** insieme: con `tabella` divergono (vedi "Affluenti"); con `sfioro` provati solo
  per 3000 passi.
- **Ks equivalente delle tabelle** ricavato dalla pendenza del pelo libero senza l'altezza cinetica:
  lascia scarti di 1-2 cm in media e fino a 10 cm dove il profilo 2D è irregolare. Per ora accettato.
- **Geometrie non aggiornate alla condizione di valle attuale:** `S_200m`, rettangolare e `vaia` hanno
  ancora l'ultima tabella con il Ks dalla pendenza del pelo libero; vanno ricostruite prima di
  riusarle. Anche le simulazioni in `output/S_50m_beta/` sono state fatte con il Ks 33 all'uscita, e le
  tabelle di `S_50m_beta/` vengono ancora dalla mesh vecchia.
- **Livello oltre le tabelle in S2100-S2150** al colmo (fino a 3,5 cm, valori estrapolati): con le
  tabelle nuove succede in tutti i fittizi.
- **Riferimenti a `calcolo_tabelle_daBM` rimasti nel repository** dopo che lo script è uscito (`9a39823`):
  `strumenti/confronto_valle.jl` (scala degli scalini, ora assente), il generatore dei PDF (`pdf_15_21.py`: il PDF 21
  non si rigenera; citazioni anche in `pdf_01_07.py` e `pdf_08_14.py`), un commento nel solutore,
  `calibrazione_scambio/leggimi.md`, `Resoconto_modello_1D.md` (§3 e §14) e
  `output/S_50m_hq/nuova_geometria/confronto_g14_nuova.jl`. Da decidere se puntarli alla nuova posizione o toglierli.
- **Varie:**
  - `THOMAS_ALGORITHM!` alloca due vettori a ogni chiamata;
  - `strumenti/controllo_input.jl` calcola il tirante iniziale con la sola portata di monte e un
    minimo di 10 cm, non con la partenza cumulata (stampa gli affluenti letti dal file);
  - gli strumenti leggono solo le prime 15 righe di `settings.txt` e non sanno dello scambio `tabella`, del ramo
    secondario né dei ponti (`controllo_input.jl` stampa ramo e ritardi degli affluenti).

## Ultimo commit descritto

`c105d4c` ("introduzione ponti e sistemazione della loro posizione", 04/12/2026). Commit descritti in questo
aggiornamento (da `a929a75`; `f213ee4` e `08b32de` avevano già aggiornato `CLAUDE.md` per ramo, Ω_s e affluenti):
- `c105d4c`: ponti come condizioni al contorno interne (`Source/ponti.jl`, solutore, riga 18 di `settings.txt` letta da
  `module.jl` e `struct.jl`), `input/ponti/ponti_brenta_completo.csv`, grafici dei ponti in `output/vaia/grafici/`;
- `ce643e5`: `output/vaia` (Vaia sul Brenta completo, senza ponti) e le prime GIF; `settings.txt` con i percorsi
  `input/geometria/Brenta/...`;
- `fc728e7`: area media alle interfacce in simulazione (upwind solo nel riempimento), `dt = CFL·dx/(2·amax)`, Newton con
  `TOL_NEWTON`, output ogni `dt_output` (riga 17) con i file sempre aperti (`WRITE_OUTPUT!`, `CLOSE_OUTPUT!`), codice di
  uscita `Cint`; tolti gli output vecchi, le geometrie del Test_Brenta e le altre del Brenta (`_20`, `_40_EN`,
  `Brenta_caldonazzo_borgo`) e i riferimenti `ns_channel_*`;
- `6173009`: geometrie `Brenta_completo_40_20h_EN` (Ks 30) e `_40_20h_EN_Fr` (tabelle lenta e veloce);
- `3e9823f`, `3340f6c`, `77e7c25`: curva `qq_diversione.csv` della diversione;
- `08b32de`: ramo secondario, Ω_s nel Newton, affluenti del Brenta completo (`affluenti_completo.csv`) con ritardi;
- `0ec2019`, `3340f6c`, `14aec05`, `24116d2`: geometrie del Brenta (Engelund, 40 e 20 scalini, Caldonazzo-Borgo), poi in
  parte tolte in `fc728e7`;
- `14aec05`, `148a0b7`, `7030e63`: riferimenti 2D del Brenta completo (Vaia, Vaia_IC, novembre, aprile, gennaio, scalini)
  e di Caldonazzo-Borgo, riferimenti dei fittizi spostati in `reference/fittizi_ns_50/`, idrogrammi degli eventi 2018 e
  degli scalini;
- `79a1e89`: `analisi_livello_Borgo.pdf`, `vaia/affluenti_caldonazzo_borgo.csv`;
- `9a8709c`: note su affluenti, ponti e diversione in `Resoconto_modello_1D.md`.

Aggiornamento precedente, fino ad `a929a75` ("aggiunte scale di deflusso ponti", 23/11/2026):
- `a929a75`: scale di deflusso di P13, P20, P27, Bordignon e Filippini, `IN_PT_BORD.txt` e `SIFONE.txt` in
  `input/hq_relations/`; in `hq_P17_dtm.csv` la quota a 125 m³/s torna 426,885 come nel 2D (vedi "Scale di deflusso
  dei manufatti");
- `9a39823`: `calcolo_tabelle_daBM/` (script e input) tolto dal repository, diventato un processo indipendente;
- `f9e6507`: tolta la cartella `relazione_TIP/` (immagini e documenti aggiunti in `9d0d4c8`, mai descritti qui);
- `9d0d4c8`, `53a13af` e `7aa0017`: le modifiche elencate qui sotto, che nell'aggiornamento precedente erano ancora
  da committare (`7aa0017`: PDF controllati e `bilancio.txt` come somma dei termini).

Commit `9d0d4c8`, `53a13af` e `7aa0017` (già descritti qui sopra):
- affluenti da un file (`nome,idrogramma,sezione`) indicato in `settings.txt`, che passa da 33 a 15 righe e perde la
  riga del Ks: `Source/` (`struct.jl`, `module.jl` con `READ_TRIBUTARIES`, `subroutines.jl`, solutore),
  `settings.txt`, nuovo `input/idrogrammi/vaia/affluenti.csv`, `strumenti/` (righe lette), `controllo_input.jl`,
  `calibrazione_scambio/esegui.jl` e commenti, `Resoconto_modello_1D.md`, PDF 02, 05, 06 e numeri di riga negli altri;
  in `CLAUDE.md` le istruzioni per inserire gli idrogrammi di un evento ("Idrogrammi di un evento");
- `bilancio.txt` scritto come somma dei termini con il loro segno, che deve fare zero (`BILANCIO_DI_MASSA` in
  `writing.jl`; i risultati del modello non cambiano), e commento della riga 15 nel solutore;
- PDF 16 (derivazione completa dell'instabilità dello scambio dalla tabella) e PDF 17 (serbatoio della piana
  approfondito: schema, serbatoio lineare, dimostrazioni dei limiti, passo con i numeri, simulazione 0-D sintetica);
- `approfondimenti/`: PDF resi generali (tolti risultati e riferimenti alle prove sul Test_Brenta, esempi con dati
  sintetici di `tabella_sintetica` e `idrogramma_sintetico` in `genera/stile.py`), codice senza commenti e a capo dentro
  il riquadro, titoli che non restano soli in fondo alla pagina, correzioni al testo dei PDF 1 e 3, notazione delle
  lunghezze come nel report del progetto Adige (Δx_i = distanza tra le sezioni i e i+1 = `dx_b[i]`, Δx_{i−1/2} =
  lunghezza della cella i = `dx_int[i]`).

Commit `d8966ad` (già descritto qui sopra): `Resoconto_modello_1D.md` con l'elenco dei PDF in testa e un link alla fine
di ogni sezione, `approfondimenti/` con i 21 PDF e il generatore (la cache delle immagini non va nel repository,
`.gitignore`), `CLAUDE.md` con `settings.txt` committato sulla prova a 24 h.

Commit `f3340ce` e `ad0c802` (già descritti qui sopra): serbatoio attivo (riga 33, `piana_attiva`, `Q_extra`),
`esegui.jl`, `simula_fittizi.jl`, `attivo.jl`, `riepilogo_attivo.jl` e risultati e grafici 12-13 in `calibrazione_scambio/`,
`output/Volume_in_out/svuotamento_32h/` e `svuotamento_24h/` con i grafici 1-15, `confronto/` e
`strumenti/confronto_simulazioni_2D.jl`, `settings.txt` con la riga 33.

Commit `a451948`, `1c1278c` e `28c071f` (già descritti qui sopra): rilascio lento (riga 32, `T_lento`, `w_rientro`),
controllo del bilancio di massa (`BILANCIO_DI_MASSA`, `bilancio.txt`), `strumenti/grafico_volumi.jl` (grafico 15),
`confronto_reference.jl` con `Q_lat.csv`, `confronto_valle.jl` con le cartelle `_q2`/`_q5`, legende spostate,
`output/Volume_in_out/fittizio_1` … `fittizio_4` con i grafici 1-15, taratura del rilascio lento in
`calibrazione_scambio/` (grafici 9-11), `Resoconto_modello_1D.md` (spiegazione del codice come flusso di lavoro).

Commit `07dc616` e `693a592` (già descritti qui sopra): scambio laterale scelto con la riga 28 (`sfioro`,
`tabella`, `nessuno`), lettura della colonna ΔQ (`READ_EXCHANGE`), serbatoio della piana con soglia, T e ritardo
(righe 29-31, `VOLUME_AT`), bilancio del riempimento con lo scambio netto, output `Q_lat.csv` e `IC_Q_lat.csv`,
cartella `calibrazione_scambio/` con codici, risultati e grafici 1-8.

Commit descritti nell'aggiornamento precedente: `f842f23` (riferimenti 2D dei fittizi rifatti con la mesh nuova,
`strumenti/estrai_wse_2D.jl`, `output/S_50m/fittizio_N` e grafico 14 rifatti, `output/S_50m_hq/riferimenti_nuovi/`),
`660e5a8`/`ff6cb56` (scalini 2D a 2 m³/s in `calcolo_tabelle_daBM/input/S_0050_6000_q2/`, quelli vecchi spostati
in `_q5`, `reference/ns_50_scalini_*.csv`), `ecad5e4` (tabelle `S_50m_q2`), `ebbf337` (colonne ΔQ e ΔQ_s).

Commit descritti in precedenza: fino a `21b8f7a`, poi `c753289`-`373ba48` (geometria a 50 m, risultati
dei fittizi, grafici), `d7ee4e6` e `282eaf2` (analisi dei livelli e della condizione di valle),
`e034518` (calcolo di β e prova `S_50m_beta`), `0a2e2cd` (condizione di valle dalla tabella, β = 1 con
la geometria `S_50m_beta` tenuta da parte, scrittura diretta delle tabelle, `settings.txt` a 50 m,
grafici 12-13, ragionamenti su rientro e nodestring), `5a4b1a0` (grafici 13_1, 13_2 e 14, sezioni che
sfiorano nel grafico 8, note sul ponte P17 e sullo sfioro a valle di 2,5 km), `23c5d31` (mesh e scalini
2D nuovi, tabelle a 50 m rifatte, argine di S2950 corretto, `sections_dx.csv` → `centerpoints.csv`,
scala del ponte in `input/hq_relations/`, prime due prove del prototipo del ponte in `output/S_50m_hq/`).
Strumenti utili per i riempimenti:
`strumenti/confronto_spinup.jl` (`<cartella dei grafici> <cartella 1> <cartella 2> ...`) e
`strumenti/confronto_simulazioni.jl` (stessi argomenti, per le simulazioni; non distingue cartelle con
lo stesso nome e salta le differenze se gli istanti sono diversi).
