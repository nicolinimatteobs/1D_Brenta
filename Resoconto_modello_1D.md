# Resoconto del modello 1D_Brenta

Questo documento spiega come funziona il modello idraulico 1D del fiume Brenta, seguendo il percorso del
codice dal lancio della simulazione fino ai risultati. È pensato per chi apre il progetto per la prima
volta: per ogni passaggio spiega che cosa si calcola, perché, e riporta il pezzo di codice che lo fa.

Il codice è scritto in Julia. I file del modello sono in `Source/`, la configurazione in `settings.txt`,
gli strumenti per grafici e confronti in `strumenti/`. Per lo stato dei risultati e la storia delle
scelte fatte vedi `CLAUDE.md`.

Il resoconto descrive il codice del commit `c105d4c` (4 dicembre 2026): Brenta completo con il ramo secondario del
Brenta Vecchio e i ponti come condizioni al contorno interne.

Gli estratti di codice sono presi dai sorgenti; per leggibilità a volte sono leggermente semplificati
(senza le macro di ottimizzazione come `@inbounds`, senza righe commentate, con `...` dove si salta una
parte). I nomi delle funzioni e delle variabili sono quelli veri, quindi si ritrovano con una ricerca nel
codice.

---

## Indice

1. [A cosa serve](#1-a-cosa-serve)
2. [Le equazioni](#2-le-equazioni)
3. [I file del progetto](#3-i-file-del-progetto)
4. [Come si lancia](#4-come-si-lancia)
5. [Il flusso di lavoro in sintesi](#5-il-flusso-di-lavoro-in-sintesi)
6. [Passo 1: lettura di `settings.txt`](#6-passo-1-lettura-di-settingstxt)
7. [Passo 2: geometria, griglia e tabelle delle sezioni](#7-passo-2-geometria-griglia-e-tabelle-delle-sezioni)
8. [Passo 3: idrogrammi e affluenti](#8-passo-3-idrogrammi-e-affluenti)
9. [Passo 4: lo stato iniziale](#9-passo-4-lo-stato-iniziale)
10. [Passo 5: il ciclo temporale](#10-passo-5-il-ciclo-temporale)
11. [Passo 6: lo scambio laterale con la piana](#11-passo-6-lo-scambio-laterale-con-la-piana)
12. [Passo 7: fine del riempimento e bilancio di massa](#12-passo-7-fine-del-riempimento-e-bilancio-di-massa)
13. [I file di uscita](#13-i-file-di-uscita)
14. [Da dove vengono le tabelle: `calcolo_tabelle_daBM`](#14-da-dove-vengono-le-tabelle-calcolo_tabelle_dabm)
15. [Strumenti per grafici e confronti](#15-strumenti-per-grafici-e-confronti)
16. [Glossario delle variabili](#16-glossario-delle-variabili)
17. [Limiti noti](#17-limiti-noti)

### Approfondimenti in PDF

Per ogni passo c'è un PDF che lo spiega nel dettaglio, con le equazioni, i flowchart, il codice e esempi con dati
sintetici. I link sono anche alla fine di ogni sezione. I PDF si rigenerano con
`python approfondimenti/genera/genera.py` (serve `reportlab`).

**Attenzione:** i PDF sono stati generati con il codice di `a929a75`, prima del ramo secondario, della derivata Ω_s nel
Newton, del nuovo passo temporale, del salvataggio a intervalli e dei ponti: per queste parti vale questo resoconto.

- [01 · Equazioni e schema numerico](approfondimenti/01_equazioni_e_schema.pdf)
- [02 · Lettura di settings.txt](approfondimenti/02_lettura_settings.pdf)
- [03 · Geometria e griglia sfalsata](approfondimenti/03_geometria_e_griglia.pdf)
- [04 · Le tabelle delle sezioni](approfondimenti/04_tabelle_delle_sezioni.pdf)
- [05 · Gli idrogrammi](approfondimenti/05_idrogrammi.pdf)
- [06 · Gli affluenti](approfondimenti/06_affluenti.pdf)
- [07 · Lo stato iniziale](approfondimenti/07_stato_iniziale.pdf)
- [08 · Interfacce e passo temporale](approfondimenti/08_interfacce_e_passo_temporale.pdf)
- [09 · La parte esplicita](approfondimenti/09_parte_esplicita_rusanov.pdf)
- [10 · L'attrito implicito](approfondimenti/10_attrito_implicito.pdf)
- [11 · Il sistema per i livelli](approfondimenti/11_sistema_dei_livelli.pdf)
- [12 · Newton + Thomas](approfondimenti/12_newton_thomas.pdf)
- [13 · Portate, salvataggio, tabelle](approfondimenti/13_portate_salvataggio_tabelle.pdf)
- [14 · Il controllo dei NaN](approfondimenti/14_controllo_nan.pdf)
- [15 · Lo sfioro sugli argini](approfondimenti/15_sfioro_argini.pdf)
- [16 · Lo scambio dalla tabella ΔQ](approfondimenti/16_scambio_tabella.pdf)
- [17 · Il serbatoio della piana](approfondimenti/17_serbatoio_della_piana.pdf)
- [18 · La fine del riempimento](approfondimenti/18_fine_riempimento.pdf)
- [19 · Il bilancio di massa](approfondimenti/19_bilancio_di_massa.pdf)
- [20 · I file di uscita](approfondimenti/20_file_di_uscita.pdf)
- [21 · La costruzione delle tabelle](approfondimenti/21_costruzione_tabelle.pdf)

---

## 1. A cosa serve

Il modello simula la propagazione di una piena lungo un fiume rappresentato da una sequenza di **sezioni
trasversali**. Nella configurazione attuale è il **Brenta completo**: 738 sezioni ogni 50 m, di cui 677 sul Brenta
da Caldonazzo (B00000) a B33800 e 61 sul Brenta Vecchio (V00000-V03000), un **ramo secondario** che si stacca dal
Brenta a monte di Borgo e vi rientra più a valle. Dato l'idrogramma in ingresso da monte e quelli dei 18 affluenti,
calcola in ogni sezione e in ogni istante il **livello del pelo libero** e la **portata**. I sei ponti principali
sono rappresentati con la loro scala di deflusso. (Il modello è stato sviluppato prima su un tratto di prova di 6 km,
il Test_Brenta, con 120 sezioni da S0050 a S6000: alcuni esempi più avanti vengono da lì.)

Il modello è "1D": in ogni sezione c'è un solo livello e una sola velocità media. Le caratteristiche della
sezione (area bagnata, larghezza, raggio idraulico, scabrezza) non sono descritte con la geometria, ma con
**tabelle** ricavate da un modello 2D (BASEMENT) del tratto: per ogni sezione e per ogni livello la tabella
dice quanto valgono area, larghezza, attrito e così via. Lo scopo del lavoro è avere un modello molto più
veloce del 2D (pochi secondi invece di ore) che ne riproduca il comportamento.

Parole chiave usate nel testo:

| Termine | Significato |
|---|---|
| **sezione** | punto del fiume in cui si calcola il livello (centro di una cella) |
| **interfaccia** | confine tra due celle, dove si calcola la portata |
| **livello** (η, `eta`) | quota del pelo libero [m s.l.m.] |
| **tirante** (h) | livello meno quota del fondo (talweg) [m] |
| **riempimento** (o condizioni iniziali, `IC`) | prima fase del calcolo: il fiume viene portato all'equilibrio con la portata iniziale, poi parte la piena |
| **scambio laterale** | acqua che esce dal canale verso la piana alluvionale o che vi rientra |
| **canale** | il canale principale (il Brenta) o il ramo secondario (il Brenta Vecchio): ognuno ha le sue sezioni e si risolve con lo stesso schema |
| **ponte** | interfaccia in cui la portata è data dalla scala di deflusso del ponte invece che dalla quantità di moto |

---

## 2. Le equazioni

Il modello risolve le **equazioni di de Saint-Venant** in forma 1D, scritte per l'area bagnata `A` e la
portata `Q`:

**Continuità** (conservazione del volume): la variazione di area nel tempo è data dalla differenza tra la
portata che entra e quella che esce dalla cella, più gli apporti laterali (affluenti, scambio con la piana):

```
∂A/∂t + ∂Q/∂x = q_lat
```

**Quantità di moto**: la variazione di portata dipende dal trasporto (termine convettivo), dalla pendenza
del pelo libero e dall'attrito:

```
∂Q/∂t + ∂(β·Q²/A)/∂x + g·A·∂η/∂x + g·A·J = 0
```

dove `β` è il coefficiente di quantità di moto (1 per velocità uniforme nella sezione), `g = 9,81 m/s²` e
`J` è la pendenza d'attrito. L'attrito è scritto alla Manning/Strickler:

```
J = u·|u| / (Ks²·Rh^(4/3))     con u = Q/A
```

Nel codice si usa la quantità `jden = Ks²·Rh^(4/3)/g`, presa direttamente dalla tabella, così che il termine
d'attrito diventa `g·A·J = γ·Q` con

```
γ = |u| / jden
```

`γ` ha le dimensioni di 1/s e si tratta in modo **implicito** (vedi §10.4): è questo che rende lo schema
stabile anche con passi temporali grandi.

### Lo schema semi-implicito

Le equazioni si risolvono con uno **schema semi-implicito alle differenze finite su griglia sfalsata**
(livelli nelle sezioni, portate nelle interfacce):

- il **termine convettivo** è esplicito (calcolato con i valori del passo precedente), con un flusso di tipo
  **Rusanov**;
- l'**attrito** è implicito;
- il **gradiente del pelo libero** è implicito: sostituendo l'equazione della quantità di moto in quella di
  continuità si ottiene un'equazione nei soli livelli `η` del nuovo passo, non lineare (perché `A` dipende
  da `η` tramite le tabelle), che si risolve con il **metodo di Newton**. A ogni iterazione il sistema
  lineare è **tridiagonale** e si risolve con l'**algoritmo di Thomas**.

Il dettaglio è nel §10.

> **Approfondimento (PDF):** [01 Equazioni e schema numerico](approfondimenti/01_equazioni_e_schema.pdf)

---

## 3. I file del progetto

| Percorso | Contenuto |
|---|---|
| `main.jl` | Punto di partenza: carica il modulo e lancia la simulazione |
| `Source/Run_Simulation.jl` | Modulo `RUN_SIMULATION` che include tutti gli altri file |
| `Source/struct.jl` | `struct Parametri`: tutti i parametri letti da `settings.txt` |
| `Source/module.jl` | Lettura di `settings.txt` (`INITIAL_SETTINGS!`), degli affluenti (`READ_TRIBUTARIES`) e del ramo (`READ_BRANCH`), dimensioni dei file, allocazione dei vettori |
| `Source/subroutines.jl` | Funzioni di servizio: griglia, lettura delle tabelle (`READ_VALUES`, `AREA_SLOPE`), moto uniforme, idrogrammi, curva della diversione, Thomas, controlli |
| `Source/writing.jl` | Scrittura dei file di uscita e del bilancio di massa |
| `Source/ponti.jl` | Ponti: lettura del file dei ponti e delle scale di deflusso, portata del ponte |
| `Source/Semi_Implicit_Brenta_2D_1D.jl` | **Il solutore**: i canali, stato iniziale, riempimento e simulazione |
| `settings.txt` | Configurazione (letta per posizione, riga per riga) |
| `input/geometria/Brenta/<caso>/` | Tabelle delle sezioni (`tabella_sezioni.csv`), geometria (`localslope_xcoord.csv`) e `topologia_sezioni.csv` (nome e asta di ogni sezione: `B` Brenta, `V` Brenta Vecchio) |
| `input/idrogrammi/<evento>/` | Idrogrammi `t [s], Q [m³/s]` di monte e degli affluenti, e il file degli affluenti |
| `input/rami/` | File del ramo secondario |
| `input/ponti/` | File dei ponti |
| `input/hq_relations/` | Scale di deflusso dei ponti e curva portata-portata della diversione |
| `output/<caso>/` | Risultati (il ramo in `output/<caso>/ramo/`) |
| `reference/` | Risultati del modello 2D usati come riferimento |
| `strumenti/` | Grafici e confronti (fatti per il Test_Brenta) |
| `calibrazione_scambio/` | Taratura dei parametri dello scambio con la piana (Test_Brenta) |

Il modulo è assemblato così (`Source/Run_Simulation.jl`):

```julia
module RUN_SIMULATION
    using Printf, Parameters, UnPack, Infiltrator, LinearAlgebra, BenchmarkTools

    include("struct.jl")
    include("module.jl")
    include("subroutines.jl")
    include("writing.jl")
    include("ponti.jl")
    include("Semi_Implicit_Brenta_2D_1D.jl")

    export SEMI_IMPLICIT_BRENTA_2D_1D!
end
```

e `main.jl` si limita a lanciarlo:

```julia
include("Source/Run_Simulation.jl")
using .RUN_SIMULATION
RUN_SIMULATION.SEMI_IMPLICIT_BRENTA_2D_1D!()
```

---

## 4. Come si lancia

Dalla cartella del progetto, con l'ambiente del progetto attivo (`--project=.`):

```bash
julia --project=. -e "using Pkg; Pkg.instantiate()"   # solo la prima volta: installa i pacchetti
julia --project=. -O2 main.jl                        # stato iniziale + simulazione
```

Dalla REPL di Julia: `using Pkg; Pkg.activate(".")` e poi `include("main.jl")`. Se Julia non trova un
pacchetto (es. `Infiltrator`) di solito è perché l'ambiente del progetto non è attivo.

Prima di lanciare si controlla `settings.txt` (vedi §6): soprattutto le righe 1-2 (tabelle e geometria),
3 (idrogramma di monte), 4 (affluenti), 5 (cartella dei risultati), 9-15 (affluenti attivi e scambio con la piana),
16 (ramo secondario) e 18 (ponti).

Una simulazione della piena di Vaia sul Brenta completo (139 h) dura circa 15 s, compresa la compilazione.

---

## 5. Il flusso di lavoro in sintesi

```mermaid
flowchart TD
    A[main.jl] --> B[INITIAL_SETTINGS!<br/>legge settings.txt, affluenti, ramo]
    B --> D[LOAD_GEOMETRY, LOAD_SECTION_TABLES<br/>canali: NEW_CHANNEL e SPATIAL_DOMAIN!]
    D --> D2[READ_BRIDGES<br/>ponti e scale di deflusso]
    D2 --> E[LOAD_ALL_HYDROGRAPHS!<br/>idrogrammi e durata]
    E --> F[Stato iniziale<br/>prima il ramo, poi il principale:<br/>portate cumulate e moto uniforme]
    F --> G{Ciclo temporale}
    G --> H[INTERFACES!: grandezze alle interfacce<br/>passo dt comune ai canali]
    H --> H2[affluenti e scambio con la piana]
    H2 --> R[ramo: SOLVE_CHANNEL!<br/>con la portata della diversione]
    R --> I[principale: SOLVE_CHANNEL!<br/>perde la diversione, riceve l'uscita del ramo]
    I --> L[avanzamento del tempo<br/>salvataggio ogni dt_output]
    L --> M{riempimento?}
    M -- sì, non ancora fermo --> G
    M -- sì, fermo --> N[inizio simulazione: time = 0]
    N --> G
    M -- no --> O{fine idrogramma?}
    O -- no --> G
    O -- sì --> P[BILANCIO_DI_MASSA<br/>bilancio.txt]
```

`SOLVE_CHANNEL!` fa, per un canale, tutta la seconda parte del passo: convezione esplicita (`qstar`), sistema
tridiagonale con le sorgenti, Newton + Thomas sui livelli (con i ponti) e nuove portate (§10.3-10.8).

La stessa funzione, `SEMI_IMPLICIT_BRENTA_2D_1D!`, fa sia il **riempimento** sia la **simulazione**: la
variabile `IC` vale 1 durante il riempimento e 0 dopo. Le differenze tra le due fasi sono poche: portata di
monte costante, passo massimo più piccolo e area alle interfacce upwind durante il riempimento, file di uscita
diversi (`IC_*.csv`).

> **Approfondimento (PDF):** [01 Equazioni e schema numerico](approfondimenti/01_equazioni_e_schema.pdf)

---

## 6. Passo 1: lettura di `settings.txt`

`settings.txt` è letto **per posizione**: conta il numero di riga, non c'è un'etichetta. Le prime 18 righe
sono la configurazione; dopo ci sono una legenda e vecchie configurazioni, che il modello ignora. Le righe 16 e 18
vuote valgono `nessuno` e la 17 vuota vale 900, quindi i file più corti restano validi.

| Riga | Contenuto | Esempio |
|---|---|---|
| 1 | Tabelle delle sezioni | `input/geometria/Brenta/Brenta_completo_40_20h_EN/tabella_sezioni.csv` |
| 2 | Geometria | `input/geometria/Brenta/Brenta_completo_40_20h_EN/localslope_xcoord.csv` |
| 3 | Idrogramma in ingresso da monte | `input/idrogrammi/vaia/Caldonazzo.csv` |
| 4 | File degli affluenti (o `nessuno`), vedi §8.2 | `input/idrogrammi/vaia/affluenti_completo.csv` |
| 5 | Cartella dei risultati (creata se non esiste) | `output/vaia` |
| 6 | Tempo iniziale [s] | `0` |
| 7 | Passo temporale massimo [s] | `60` |
| 8 | Numero massimo di passi | `1e9` |
| 9 | Affluenti attivi | `si` / `no` |
| 10 | Scambio laterale con la piana | `sfioro` / `tabella` / `nessuno` |
| 11 | Serbatoio della piana: soglia [m³] | `150000` |
| 12 | Serbatoio della piana: tempo di svuotamento [h] | `0.5` |
| 13 | Serbatoio della piana: ritardo [h] | `1` |
| 14 | Serbatoio della piana: rilascio lento [h] | `24` |
| 15 | Serbatoio attivo | `si` / `no` |
| 16 | File del ramo secondario (o `nessuno`), vedi §10.11 | `input/rami/brenta_vecchio.csv` |
| 17 | Intervallo di salvataggio dei risultati [s], vedi §10.9 | `900` |
| 18 | File dei ponti (o `nessuno`), vedi §10.12 | `input/ponti/ponti_brenta_completo.csv` |

La lettura è in `INITIAL_SETTINGS!` (`Source/module.jl`):

```julia
function INITIAL_SETTINGS!()
    # Legge le prime 18 righe e rimuove spazi (readline restituisce "" a fine file)
    righe = open("settings.txt", "r") do f
        [strip(readline(f)) for _ in 1:18]
    end
    parametri_sezioni = righe[1]
    local_slope       = righe[2]
    file_monte        = righe[3]
    file_affluenti    = righe[4]
    output_dir        = righe[5]
    time              = parse(Float64, righe[6])
    dtmax             = parse(Float64, righe[7])
    Nmax              = round(Int, parse(Float64, righe[8]))
    con_affluenti     = PARSE_SI_NO(righe[9], "riga 9 di settings.txt (affluenti attivi)")
    scambio           = PARSE_SCAMBIO(righe[10])
    V_soglia          = PARSE_NON_NEGATIVO(righe[11], ...)
    T_piana           = 3600.0 * PARSE_NON_NEGATIVO(righe[12], ...)   # ore → secondi
    tau_piana         = 3600.0 * PARSE_NON_NEGATIVO(righe[13], ...)
    T_lento           = 3600.0 * PARSE_NON_NEGATIVO(righe[14], ...)
    piana_attiva      = PARSE_SI_NO(righe[15], "riga 15 di settings.txt (serbatoio attivo)")
    dt_output         = isempty(righe[17]) ? 900.0 : PARSE_NON_NEGATIVO(righe[17], ...)

    # Dimensioni lette dai file: righe e colonne delle tabelle, sezioni dal file della geometria
    n_row, n_col = FILE_SIZE(parametri_sezioni)
    imax, _      = FILE_SIZE(local_slope)
    ...
    # Affluenti dal file della riga 4, letto solo se sono attivi
    aff_nomi, aff_file, aff_sez, aff_rit = con_affluenti ? READ_TRIBUTARIES(file_affluenti, imax) :
                                                           (String[], String[], Int[], Float64[])
    # Ramo secondario dal file della riga 16
    ramo = READ_BRANCH(righe[16], local_slope, imax)

    return Parametri(parametri_sezioni, local_slope, file_monte, aff_nomi, aff_file, aff_sez, aff_rit, ramo, output_dir,
                     time, dtmax, Nmax, con_affluenti, scambio, V_soglia, T_piana, tau_piana, T_lento,
                     piana_attiva, n_row, imax, n_col, dt_output, String(righe[18]))
end
```

Note:

- Il **numero di sezioni** `imax` e la dimensione delle tabelle **non si scrivono a mano**: sono ricavati
  contando le righe dei file (`FILE_SIZE`).
- I valori non validi fermano il programma con un messaggio che indica la riga sbagliata
  (`PARSE_SI_NO`, `PARSE_SCAMBIO`, `PARSE_NON_NEGATIVO`); lo stesso vale per un idrogramma di monte che non
  esiste e per gli errori nel file degli affluenti (`READ_TRIBUTARIES`, §8.2).
- Tutti i parametri finiscono nella `struct Parametri` (`Source/struct.jl`), che il solutore "spacchetta"
  all'inizio con `@unpack`:

```julia
params = INITIAL_SETTINGS!()
@unpack imax, n_col, n_row, dtmax, Nmax, con_affluenti, scambio, V_soglia, T_piana, tau_piana, T_lento, piana_attiva,
        parametri_sezioni, local_slope, output_dir, time, aff_sez, aff_rit, ramo, dt_output = params
```

Il file dei ponti (`params.file_ponti`) è letto più avanti, quando la geometria è caricata (§10.12).

Ogni canale ha i suoi vettori: `NEW_CHANNEL` chiama `ALLOCATE_ARRAYS!(n)` con il numero `n` di sezioni del canale e li
crea inizializzati a zero; quelli lunghi `n` stanno nelle sezioni (es. `eta`, `A_b`), quelli lunghi `n+1` nelle
interfacce (es. `q`, `A_int`). Vedi §10.11.

> **Approfondimento (PDF):** [02 Lettura di settings.txt](approfondimenti/02_lettura_settings.pdf)

---

## 7. Passo 2: geometria, griglia e tabelle delle sezioni

### 7.1 La geometria

Il file della geometria (riga 2) ha una riga per sezione:

```
section, local_slope, x_coord_[m], talweg_[m], argine_dx_[m], argine_sx_[m]
```

- `local_slope`: pendenza del fondo (negativa verso valle; nel codice si usa il valore assoluto);
- `x_coord`: ascissa della sezione lungo il fiume;
- `talweg`: quota del punto più basso della sezione (serve per il tirante);
- `argine_dx`, `argine_sx`: quote delle sommità arginali (facoltative; servono allo sfioro).

```julia
function LOAD_GEOMETRY(filename, imax)
    _, n_col = FILE_SIZE(filename)
    data = Array{Float64}(undef, imax, n_col)
    LOAD_DATA!(data, filename, imax, n_col)
    argine_dx = n_col >= 6 ? data[:, 5] : fill(Inf, imax)   # senza argini: Inf, quindi niente sfioro
    argine_sx = n_col >= 6 ? data[:, 6] : fill(Inf, imax)
    return (bx = data[:, 2], x_b = data[:, 3], b_min = data[:, 4], argine_dx, argine_sx)
end
```

### 7.2 La griglia sfalsata

Ogni sezione è il centro di una **cella**; le celle confinano nelle **interfacce**. I livelli si calcolano
nelle sezioni, le portate nelle interfacce:

```
interfaccia:   1        2        3                imax     imax+1
               |   ●    |   ●    |   ●    ...  |    ●    |
sezione:           1        2        3               imax
               q[1]    q[2]     q[3]          q[imax]  q[imax+1]
                  eta[1]   eta[2]   eta[3]        eta[imax]
```

`q[1]` è la portata in ingresso da monte, `q[imax+1]` quella in uscita a valle.

`SPATIAL_DOMAIN!` (`Source/subroutines.jl`) calcola le distanze:

```julia
function SPATIAL_DOMAIN!(imax, x_b, dx_b, x_int, dx_int)
    for i in 1:imax-1
        dx_b[i] = x_b[i+1] - x_b[i]                 # distanza tra due sezioni consecutive
    end
    dx_int[1] = dx_b[1]
    for i in 2:imax-1
        dx_int[i] = 0.5 * (dx_b[i] + dx_b[i-1])     # lunghezza della cella attorno alla sezione i
    end
    dx_int[imax] = dx_b[imax-1]
    for i in 2:imax
        x_int[i] = 0.5 * (x_b[i] + x_b[i-1])        # posizione delle interfacce
    end
    x_int[1]      = -x_int[2]
    x_int[imax+1] = x_b[imax] + (x_b[imax] - x_int[imax])
    return dx_b, dx_int, x_int
end
```

`dx_int` (lunghezza della cella) entra nella continuità, `dx_b` (distanza tra sezioni) nella quantità di
moto. La griglia è costruita per ogni canale con le sue sezioni (`NEW_CHANNEL`, §10.11): nel ramo `q[1]` è la
portata della diversione e `q[n+1]` quella che rientra nel Brenta.

> **Approfondimento (PDF):** [03 Geometria e griglia sfalsata](approfondimenti/03_geometria_e_griglia.pdf)

### 7.3 Le tabelle delle sezioni

Il file delle tabelle (riga 1) contiene, una sotto l'altra, le tabelle di tutte le sezioni. Ogni riga
corrisponde a un livello di una sezione, con livelli crescenti:

| Colonna | Nome | Significato |
|---|---|---|
| 1 | `sezione` | numero della sezione (1 … imax) |
| 2 | `WSE` | **quota del pelo libero** [m s.l.m.] (non il tirante) |
| 3-4 | `Ω`, `Ω_s` | area bagnata [m²] e sua derivata rispetto alla quota |
| 5-6 | `β`, `β_s` | coefficiente di quantità di moto e derivata |
| 7-8 | `jden`, `jden_s` | denominatore dell'attrito `Ks²·Rh^(4/3)/g` e derivata |
| 9-10 | `W`, `W_s` | larghezza del pelo libero [m] e derivata |
| 11-12 | `RH`, `RH_s` | raggio idraulico [m] e derivata |
| 13-14 | `ΔQ`, `ΔQ_s` | (facoltative) scambio con la piana negli scalini 2D e derivata, vedi §11 |

Le colonne `_s` sono le pendenze rispetto alla quota: servono per interpolare linearmente tra una riga e la
successiva.

Le tabelle vengono lette in una matrice e poi **trasposte** (`data[colonna, riga]`), perché in Julia è più
veloce scorrere una colonna di una matrice:

```julia
data_depth = permutedims(LOAD_SECTION_TABLES(parametri_sezioni, n_row, n_col))
first_row, last_row = SECTION_INDEX(data_depth)
ys = copy(data_depth[2, :])           # tutte le quote del pelo libero, una dopo l'altra
SPATIAL_DOMAIN!(imax, x_b, dx_b, x_int, dx_int)
```

- tutte le sezioni (principale e ramo) stanno nello stesso file, numerate da 1 a 738; il canale ricorda in `c.sez`
  i numeri delle sue sezioni, e le tabelle si leggono con quei numeri;
- `LOAD_SECTION_TABLES` accetta tabelle a 12 colonne (senza ΔQ: in quel caso aggiunge due colonne di zeri) o
  a 14;
- `SECTION_INDEX` trova dove inizia la tabella di ogni sezione: `first_row[k]` è la prima riga della sezione
  `k`, e `first_row[k+1] - 1` l'ultima;
- `last_row[k]` ricorda l'ultima riga usata per la sezione `k`: siccome il livello cambia poco da un passo
  all'altro, la riga giusta è quasi sempre la stessa o una vicina, e la ricerca è velocissima.

### 7.4 La lettura delle tabelle: `READ_VALUES`

È la funzione chiamata più spesso: dato il livello `eta` della sezione `k`, restituisce area, β, `jden`,
larghezza e raggio idraulico.

```julia
@inline function READ_VALUES(data, ys, first_row, last_row, k, eta)
    lo = first_row[k]
    hi = first_row[k+1] - 1
    z  = max(eta, ys[lo])                          # sotto la prima quota si usa la prima riga
    r  = FIND_ROW(ys, lo, hi, z, last_row[k])      # riga con ys[r] <= z < ys[r+1]
    last_row[k] = r
    d = z - ys[r]
    if r == hi && d > 0.0 && hi > lo
        # oltre l'ultima quota: estrapolazione con la pendenza dell'ultimo tratto
        p  = hi - 1
        dy = ys[hi] - ys[p]
        return (A   = data[3,hi]  + (data[3,hi]  - data[3,p]) /dy*d,
                β   = data[5,hi]  + (data[5,hi]  - data[5,p]) /dy*d,
                den = data[7,hi]  + (data[7,hi]  - data[7,p]) /dy*d,
                w   = data[9,hi]  + (data[9,hi]  - data[9,p]) /dy*d,
                rh  = data[11,hi] + (data[11,hi] - data[11,p])/dy*d)
    end
    # caso normale: interpolazione lineare con le colonne delle derivate
    return (A   = data[3,r]  + data[4,r]*d,
            β   = data[5,r]  + data[6,r]*d,
            den = data[7,r]  + data[8,r]*d,
            w   = data[9,r]  + data[10,r]*d,
            rh  = data[11,r] + data[12,r]*d)
end
```

`FIND_ROW` prova prima l'ultima riga usata e le due vicine; solo se il livello è cambiato molto passa alla
ricerca binaria.

Nelle tabelle in uso (`Brenta_completo_40_20h_EN`) la scabrezza è **Ks = 30 in tutte le sezioni e a tutti i
livelli**, quindi `jden = 30²·RH^(4/3)/g`. Con il Ks equivalente ricavato dal 2D livello per livello, `jden` poteva
saltare molto tra righe vicine, e lì l'attrito esplicito faceva oscillare la soluzione (vedi §17).

> **Approfondimento (PDF):** [04 Le tabelle delle sezioni](approfondimenti/04_tabelle_delle_sezioni.pdf)

---

## 8. Passo 3: idrogrammi e affluenti

### 8.1 Gli idrogrammi

Ogni idrogramma è un file a due colonne `t [s], Q [m³/s]`. `LOAD_ALL_HYDROGRAPHS!` legge quello di monte
(riga 3) e, se gli affluenti sono attivi, quelli elencati nel file degli affluenti (riga 4): `hydro.monte` e
`hydro.aff`, un vettore nell'ordine del file. Con gli affluenti spenti il file degli affluenti non viene letto.

La **durata della simulazione** è il tempo finale più breve tra tutti gli idrogrammi:

```julia
function HYDROGRAPH_END_TIME(hydro)
    t_fin = [hydro.monte.t[end]; [v.t[end] for v in hydro.aff]]
    tend  = minimum(t_fin)
    maximum(t_fin) != tend && println("Attenzione: tempi finali diversi, uso tend = $tend")
    return tend
end
```

Durante la simulazione la portata di un idrogramma al tempo `time + dt` si calcola con
un'**interpolazione di Lagrange su tre punti** (`LAGRANGE_INTERPOLATION!`), che segue meglio di una
retta le curve dell'idrogramma.

> **Approfondimento (PDF):** [05 Gli idrogrammi](approfondimenti/05_idrogrammi.pdf)

### 8.2 Gli affluenti

Gli affluenti (riga 9 `si`) sono elencati nel file della riga 4 di `settings.txt`: un CSV con
l'intestazione `nome,idrogramma,sezione` (più, facoltativa, `ritardo_[min]`) e una riga per affluente, da monte a
valle. Il numero di affluenti è il numero di righe, quindi per cambiarli non si tocca il codice:

```
nome,idrogramma,sezione,ritardo_[min]
Centa,input/idrogrammi/vaia/Centa.csv,40,
Ceggio,input/idrogrammi/vaia/Ceggio.csv,360,4
BrentaVecchio1,input/idrogrammi/vaia/BrentaVecchio1.csv,685,
```

Per il Brenta completo ogni evento ha il suo `affluenti_completo.csv`, con le sezioni e i ritardi della nota più
sotto. Un affluente con la sezione nel ramo (es. `BrentaVecchio1`, sezione 685) entra nel ramo.

`sezione` è il numero della sezione di sbocco (1 … `imax`); se è vuota, l'affluente k dell'elenco va nella
sezione `round(k*imax/(n_aff + 1))`, cioè gli affluenti sono distribuiti uniformemente lungo il tratto
(`input/idrogrammi/vaia/affluenti.csv`, usato sul Test_Brenta, ha i 18 affluenti dell'evento Vaia senza sezione). Con
`nessuno` nella riga 4 non entra nessun affluente. `READ_TRIBUTARIES` (`Source/module.jl`) controlla il file
all'avvio: idrogrammi che non esistono, sezioni fuori dal tratto e righe con il numero sbagliato di colonne
fermano il programma con il numero di riga. Quelli con picco di almeno 10 m³/s entrano su tre sezioni,
gli altri su una:

```julia
n_aff   = length(Qk_aff)                                                  # numero di affluenti del file
sez_aff = [aff_sez[k] > 0 ? aff_sez[k] : round(Int, k*imax/(n_aff + 1)) for k in 1:n_aff]   # sezione di ingresso
Q_soglia_aff = 10.0
semi_aff = [Q >= Q_soglia_aff ? 1 : 0 for Q in maximum.(Qk_aff)]  # sezioni in più per lato
ncel_aff = 2 .* semi_aff .+ 1                                     # sezioni su cui entra
```

`CHANNEL_TRIBUTARIES!` (nel solutore) distribuisce le portate sulle celle di un canale, considerando solo gli
affluenti che sboccano in quel canale; quelli su tre celle non escono dal canale:

```julia
function CHANNEL_TRIBUTARIES!(c, Qj, sez_aff, semi_aff, ncel_aff)
    c.Q_aff .= 0.0
    for j in eachindex(Qj)
        sez_aff[j] in c.sez || continue                 # l'affluente non sbocca in questo canale
        s = sez_aff[j] - c.sez[1] + 1                   # sezione locale del canale
        for i in max(1, s - semi_aff[j]):min(c.imax, s + semi_aff[j])
            c.Q_aff[i] += Qj[j] / ncel_aff[j]
        end
    end
    return c.Q_aff
end
```

Il **ritardo** è il tempo con cui l'idrogramma arriva alla sezione: in simulazione l'affluente al tempo `t` porta
la portata dell'idrogramma al tempo `t − ritardo`, e la prima portata finché non è arrivato:

```julia
function DELAYED_INFLOW(tk, Qk, time, dt, rit)
    t = time - rit
    t + dt <= tk[1] && return Qk[1]
    return LAGRANGE_INTERPOLATION!(length(tk), tk, Qk, t, dt)
end
```

Gli affluenti entrano **solo nella continuità** (portano volume, non quantità di moto), vedi §10.6.

> **Approfondimento (PDF):** [06 Gli affluenti](approfondimenti/06_affluenti.pdf)

---

### Note sull'ingresso degli affluenti, posizione dei ponti e diversione.
Caldonazzo 		--> most upstream (B00000)  
Centa			-> B01950  
eventualmente la quota del canale che si sdoppia va inserita in B02800  
Levico			-> B02300  
Brenta 1		-> B03600  
Brenta 2		-> B07600  
Brenta 3		-> B11750  

Diversione:  
B13200, B13250, V00000  
tra B13200 e B13250 ci sarà sicuramente una \Delta Q positiva ma non è acqua esondata, deve fare da input per il brenta vecchio. Va trattato con attenzione.  

Brenta vecchio 1	-> V00350  
Brenta vecchio 4	-> V02750  

Brenta nuovo		-> B15050  

Brenta vecchio 2	-> B15150 (circa 20 minuti di ritardo)  
Brenta vecchio 3	-> B15150 (circa 5 minuti di ritardo)  

Brenat vecchio 		-> B16100 (ingresso del brenta vecchio nel brenta nuovo)

Moggio			-> B17800 (circa 5 minuti di ritardo)  
Ceggio			-> B17950 (circa 4 minuti di ritardo)  
Maso			-> B21150 (circa 15 minuti di ritardo)  
Chieppena		-> B21500 (circa 5 minuti di ritardo)  
Brenta 4		-> B23050  
Brenta 5		-> B26950  
Brenta 6		-> B30400 (circa 10 minuti di ritardo)  
grigno 			-> B32400  


P13			-> B03850  
P17			-> B07050  
P20			-> B09800  
P27			-> B11450  
PBordignon	-> B16200  
PFilippini	-> B33100  

---


## 9. Passo 4: lo stato iniziale

Prima della piena il fiume deve essere in uno stato di equilibrio con la portata iniziale. Si parte da una
stima e poi la si lascia assestare (il "riempimento", §12.1).

**La stima iniziale.** Alle interfacce si mette la portata di monte più gli affluenti che entrano a monte
(portate "cumulate"); in ogni sezione il livello è quello di **moto uniforme** per la portata media della
cella. Con il ramo si comincia dal ramo, che riceve dalla curva della diversione (§10.11) la portata del Brenta a
monte della diversione (monte più affluenti entrati prima); poi il principale, che perde la diversione e riceve
l'uscita del ramo (`Q_ext`):

```julia
function STATO_INIZIALE!(c, Q1)
    a = c.a
    con_affluenti && CHANNEL_TRIBUTARIES!(c, Q_aff_IC, sez_aff, semi_aff, ncel_aff)
    a.q[1] = Q1
    for i in 1:c.imax
        a.q[i+1] = a.q[i] + c.Q_aff[i] + c.Q_ext[i]     # portata cumulata
    end
    for i in 1:c.imax
        a.eta[i] = UNIFORM_LEVEL(data_depth, ys, first_row, last_row, c.sez[i], 0.5*(a.q[i] + a.q[i+1]), c.bx[i]; y_min = y_ini)
    end
    c.Q_aff .= 0.0
end
if con_ramo
    Q_div = INTERP_QQ(qq, Qin_IC_target + sum(P.Q_aff[1:sez_div-1]))
    STATO_INIZIALE!(V, Q_div)
    P.Q_ext[sez_div] = -Q_div; P.Q_ext[sez_rientro] = V.a.q[V.imax+1]
end
STATO_INIZIALE!(P, Qin_IC_target)
```

Il moto uniforme usa lo **stesso attrito delle tabelle** che si usa poi in moto vario. Con `jden` la formula
di Manning diventa

```
Q = A·√(g·jden·S)
```

```julia
UNIFORM_DISCHARGE(A, den, S) = A*sqrt(9.81*den*abs(S))
```

e `UNIFORM_LEVEL` trova per **bisezione** la quota a cui questa portata vale `Q`:

```julia
function UNIFORM_LEVEL(data, ys, first_row, last_row, k, Q, S; y_min = 0.10)
    Qm(e) = (s = READ_VALUES(data, ys, first_row, last_row, k, e); UNIFORM_DISCHARGE(s.A, s.den, S))
    a = ys[first_row[k]] + y_min                 # fondo (+ tirante minimo)
    Qm(a) >= Q && return a
    b = ys[first_row[k+1]-1]                     # quota massima della tabella
    for _ in 1:60
        m = 0.5*(a + b)
        Qm(m) < Q ? (a = m) : (b = m)
    end
    return 0.5*(a + b)
end
```

In un fiume reale (sezioni diverse una dall'altra) il moto uniforme sezione per sezione non è ancora
l'equilibrio: ci sono rigurgiti. Per questo segue il riempimento.

> **Approfondimento (PDF):** [07 Lo stato iniziale](approfondimenti/07_stato_iniziale.pdf)

---

## 10. Passo 5: il ciclo temporale

Tutto il calcolo avviene in un unico ciclo, ripetuto finché non si raggiunge la fine dell'idrogramma (o il
numero massimo di passi). `canali` contiene i canali nell'ordine in cui si risolvono: prima il ramo, poi il
principale `P` (senza ramo solo `P`):

```julia
@time while nCS < Nmax
    for c in canali; c.a.qn .= c.a.q; end    # portata del passo precedente
    CFL = IC == 1 ? 0.6 : 0.95                # numero di Courant: più prudente durante il riempimento
    for c in canali; INTERFACES!(c, tol, IC); end
    ...                                       # passo dt, portata di monte, affluenti, scambio con la piana
    if con_ramo
        Q_div = INTERP_QQ(qq, P.a.q[sez_div]) # diversione dalla portata del principale al passo precedente
        SOLVE_CHANNEL!(V, Q_div, dt, ...)
        P.Q_ext .= 0.0
        P.Q_ext[sez_div]     = -Q_div         # il principale perde la diversione ...
        P.Q_ext[sez_rientro] = V.a.q[V.imax+1]  # ... e riceve l'uscita del ramo
    end
    SOLVE_CHANNEL!(P, Qin, dt, ...; ponti = ponti, jaa = jaa)
    ...                                       # tempo, bilancio, salvataggio, tabelle, fine del riempimento
end
```

### 10.1 Grandezze alle interfacce

Le tabelle danno i valori nelle sezioni (`A_b`, `β_b`, `den_γ_b`, `rh_b`); servono anche alle interfacce,
dove stanno le portate. `INTERFACES!` le calcola per un canale:

- **area**: dalla cella **a monte** (*upwind*) durante il riempimento, così una cella non cede più acqua di quanta
  ne ha; **media delle due celle** durante la simulazione;
- **attrito** (`jden`): dalla cella a monte, in entrambe le fasi;
- β e raggio idraulico: media delle due celle.

```julia
for i in 2:n
    A_int[i]     = IC == 1 ? (q[i] >= 0.0 ? A_b[i-1] : A_b[i]) : 0.5 * (A_b[i] + A_b[i-1])
    β_int[i]     = 0.5 * (β_b[i] + β_b[i-1])                 # media
    den_γ_int[i] = q[i] >= 0.0 ? den_γ_b[i-1] : den_γ_b[i]   # upwind
    rh_int[i]    = 0.5 * (rh_b[i] + rh_b[i-1])
    uf[i]   = q[i] * A_int[i]/(A_int[i]^2 + tol)             # velocità
    smax[i] = abs(β_int[i] * uf[i])                          # velocità di propagazione per Rusanov
end
c.amax = maximum(smax)
```

Perché così:

- con l'area upwind anche in simulazione, nel tratto ripido a gradini del Brenta completo (sezioni 260-320) con
  passi oltre circa 7 s nasceva un'instabilità che svuotava le celle; con la media è stabile anche con passi di 60 s;
- l'attrito con la media fa svuotare la prima cella del ramo, poco profonda e ripida, che riceverebbe l'attrito
  basso della cella a valle; upwind evita anche il "dente di sega" a monte degli affluenti quando le celle sono
  lunghe rispetto al rapporto tirante/pendenza.

### 10.2 Il passo temporale

Il passo `dt` è il più grande compatibile con la condizione di Courant (CFL) in tutti i canali, con il passo
massimo (`dt_riempimento = 5` s nel riempimento, riga 7 di `settings.txt` dopo) e con il prossimo istante di
salvataggio `t_out` (§10.9). È **lo stesso per tutti i canali**:

```julia
dt = IC == 1 ? dt_riempimento : dtmax
for c in canali
    dt = min(dt, CFL*c.dx/(2*c.amax + tol))   # c.dx: la lunghezza più corta del canale
    CHECK_NAN("calcolo di dt ($(c.nome))", nCS, time, IC; dt, uf = c.a.uf, smax = c.a.smax)
end
dt = min(dt, t_out - time)                    # non oltre il prossimo istante di salvataggio
if time + dt >= tend
    dt = tend - time           # l'ultimo passo arriva esattamente alla fine
end
if time >= tend
    break
end
```

> **Approfondimento (PDF):** [08 Interfacce e passo temporale](approfondimenti/08_interfacce_e_passo_temporale.pdf)

### 10.3 La parte esplicita: `qstar` e condizioni al contorno

`qstar` è la portata "provvisoria" che contiene solo la parte esplicita della quantità di moto (il
trasporto). La portata finale si otterrà aggiungendo il gradiente del pelo libero e l'attrito (§10.8).
Da qui al §10.8 tutto avviene dentro `SOLVE_CHANNEL!(c, Q_monte, dt, ...)`, che si chiama una volta per canale:
`Q_monte` è la portata dell'idrogramma per il principale (costante durante il riempimento) e quella della
diversione per il ramo; `n` è il numero di sezioni del canale.

```julia
for i in 1:n+1
    if i == 1
        qstar[i] = Q_monte                                    # monte
    elseif i == n+1
        # valle: moto uniforme con l'attrito della tabella dell'ultima sezione
        qstar[i] = UNIFORM_DISCHARGE(A_int[i], den_γ_int[i], bx[n])
    else
        # interne: flusso convettivo di tipo Rusanov
        fp = 0.5*(β_int[i]*uf[i]*q[i] + β_int[i+1]*uf[i+1]*q[i+1]) - 0.5*2*max(smax[i], smax[i+1])*(q[i+1]-q[i])
        fm = 0.5*(β_int[i-1]*uf[i-1]*q[i-1] + β_int[i]*uf[i]*q[i]) - 0.5*2*max(smax[i-1], smax[i])*(q[i]-q[i-1])
        qstar[i] = q[i] - dt/dx_b[i-1]*(fp - fm)
    end
    γ[i]       = abs(uf[i])/(den_γ_int[i] + 1e-14)     # coefficiente d'attrito
    A_int_g[i] = A_int[i]/(1.0 + dt*γ[i])             # area "smorzata" dall'attrito implicito
end
```

- **Monte**: la portata imposta è quella dell'idrogramma (nel ramo, quella della diversione).
- **Valle**: la portata in uscita è di moto uniforme con il `jden` della tabella dell'ultima sezione e la sua
  pendenza, `Q = A·√(g·jden·S)`. Con le tabelle a Ks = 30 è il moto uniforme con Ks 30; nelle tabelle del
  Test_Brenta `jden` dell'ultima sezione era ricavato con questa pendenza, e l'uscita seguiva la scala di deflusso
  del 2D. Nel ramo quello che esce rientra nel principale (§10.11).
- **Flusso di Rusanov**: è la media dei flussi `β·u·Q` delle due celle meno un termine di diffusione
  numerica proporzionale alla velocità massima. Rende stabile la parte convettiva.

> **Approfondimento (PDF):** [09 La parte esplicita](approfondimenti/09_parte_esplicita_rusanov.pdf)

### 10.4 Perché l'attrito è implicito

La quantità di moto discretizzata nell'interfaccia `i` è

```
q_i^(n+1) = qstar_i − g·A_int·dt/dx_b·(η_i − η_(i−1))^(n+1) − dt·γ_i·q_i^(n+1)
```

L'attrito `γ·q` è calcolato con la portata **nuova**, quindi

```
q_i^(n+1) = [qstar_i − g·A_int·dt/dx_b·(η_i − η_(i−1))^(n+1)] / (1 + dt·γ_i)
```

Il denominatore `1 + dt·γ` non va mai a zero né cambia segno: anche con attrito molto grande e `dt` grande la
portata viene smorzata ma non oscilla. È per questo che si usa `A_int_g = A_int/(1 + dt·γ)`.

> **Approfondimento (PDF):** [10 L'attrito implicito](approfondimenti/10_attrito_implicito.pdf)

### 10.5 Il sistema per i livelli

Mettendo la formula di `q^(n+1)` nella continuità della cella `i`

```
A_i(η_i^(n+1)) = A_i^n − dt/dx_int·(q_(i+1)^(n+1) − q_i^(n+1)) + dt/dx_int·(Q_aff + Q_lat + Q_ext)
```

si ottiene un'equazione che lega il livello della sezione `i` solo a quelli delle sezioni vicine `i−1` e
`i+1`:

```
A_i(η_i) + aa_i·η_(i−1) + bb_i·η_i + cc_i·η_(i+1) = rhs_i
```

con i coefficienti

```julia
for i in 2:n-1
    aa[i]  = -g*dt^2/(dx_int[i]*dx_b[i-1])*A_int_g[i]
    cc[i]  = -g*dt^2/(dx_int[i]*dx_b[i])*A_int_g[i+1]
    bb[i]  = -aa[i] - cc[i]
    rhs[i] = A_bn[i] - dt/dx_int[i]*(qstar[i+1]/(1+dt*γ[i+1]) - qstar[i]/(1+dt*γ[i]))
end
```

Nella prima e nell'ultima cella mancano rispettivamente il vicino a monte e quello a valle, e le portate al
contorno (`qstar[1]`, `qstar[n+1]`) entrano direttamente nel termine noto:

```julia
aa[1]  = 0.0
cc[1]  = -g*dt^2/(dx_int[1]*dx_b[1])*A_int_g[2]
bb[1]  = -aa[1] - cc[1]
rhs[1] = A_bn[1] - dt/dx_int[1]*(qstar[2]/(1+dt*γ[2]) - qstar[1])
aa[n]  = -g*dt^2/(dx_int[n]*dx_b[n-1])*A_int_g[n]
cc[n]  = 0.0
bb[n]  = -aa[n] - cc[n]
rhs[n] = A_bn[n] - dt/dx_int[n]*(qstar[n+1] - qstar[n]/(1+dt*γ[n]))
```

Sulle interfacce dei ponti questi coefficienti vengono poi modificati (§10.12).

> **Approfondimento (PDF):** [11 Il sistema per i livelli](approfondimenti/11_sistema_dei_livelli.pdf)

### 10.6 Gli affluenti nel termine noto

Gli affluenti si aggiungono al termine noto della continuità (volume entrato in `dt` diviso per la lunghezza
della cella). Le portate si calcolano nel ciclo principale, prima di risolvere i canali, al tempo `time + dt`
meno il ritardo:

```julia
if con_affluenti
    if IC == 1
        for c in canali; CHANNEL_TRIBUTARIES!(c, Q_aff_IC, sez_aff, semi_aff, ncel_aff); end   # prima portata
    else
        for j in eachindex(Q_aff_t)
            Q_aff_t[j] = DELAYED_INFLOW(tk_aff[j], Qk_aff[j], time, dt, aff_rit[j])
        end
        for c in canali; CHANNEL_TRIBUTARIES!(c, Q_aff_t, sez_aff, semi_aff, ncel_aff); end
    end
end
```

e dentro `SOLVE_CHANNEL!` entrano nel termine noto, insieme allo **scambio con la piana** `Q_lat` (positivo se
entra, negativo se esce, descritto nel §11) e agli **scambi con l'altro canale** `Q_ext` (diversione e rientro del
ramo, §10.11):

```julia
con_affluenti     && for i in 1:n; rhs[i] += dt/dx_int[i] * c.Q_aff[i]; end
scambio != :nessuno && for i in 1:n; rhs[i] += dt/dx_int[i] * c.Q_lat[i]; end
con_ramo          && for i in 1:n; c.Q_ext[i] != 0.0 && (rhs[i] += dt/dx_int[i] * c.Q_ext[i]); end
```

> **Approfondimento (PDF):** [06 Gli affluenti](approfondimenti/06_affluenti.pdf)

### 10.7 Newton + Thomas: i nuovi livelli

L'equazione del §10.5 non è lineare, perché l'area `A_i(η_i)` dipende dal livello tramite la tabella. Si
risolve con il **metodo di Newton**: si cerca il livello che annulla il residuo

```
f_i(η) = A_i(η_i) + aa_i·η_(i−1) + bb_i·η_i + cc_i·η_(i+1) − rhs_i
```

A ogni iterazione si linearizza. La derivata di `A_i` rispetto a `η_i` è la **pendenza dell'area nella tabella**,
`Ω_s` (colonna 4 della riga in uso, `AREA_SLOPE`): è la derivata esatta dell'area interpolata, quindi il Newton
conserva il volume. Prima si usava la larghezza `W` (colonna 9): dove le due non coincidono (righe con l'area che
cresce poco o a salti) il bilancio del riempimento sul Brenta completo non si chiudeva. La matrice del sistema è
tridiagonale con diagonale principale `Ω_s,i + bb_i` e diagonali `aa`, `cc`:

```julia
res_prec = Inf
for iNewton in 1:100
    for i in 1:n
        sec = READ_VALUES(data_depth, ys, first_row, last_row, c.sez[i], eta[i])
        A_bn[i] = sec.A
        dA[i]   = AREA_SLOPE(data_depth, ys, first_row, last_row, c.sez[i], eta[i])   # dΩ/dη = Ω_s
        if i == 1
            ff[i] = A_bn[i] + bb[i]*eta[i] + cc[i]*eta[i+1] - rhs[i]
        elseif i == n
            ff[i] = A_bn[i] + aa[i]*eta[i-1] + bb[i]*eta[i] - rhs[i]
        else
            ff[i] = A_bn[i] + aa[i]*eta[i-1] + bb[i]*eta[i] + cc[i]*eta[i+1] - rhs[i]
        end
        di[i] = dA[i] + bb[i]                            # diagonale principale
        if rh_int[i] + rh_int[i+1] < 1e-3                # cella asciutta: livello fermo
            di[i] = 1.0
            ff[i] = 0.0
        end
    end
    ...                                                  # termini dei ponti (§10.12)
    res = sqrt(sum(abs2, ff))
    (res < TOL_NEWTON || (res >= res_prec && res < 1e-6)) && break
    res_prec = res
    THOMAS_ALGORITHM!(n, isempty(ponti) ? aa : jaa, cc, di, ff, deta)   # sistema tridiagonale
    CHECK_NAN("Thomas ($(c.nome)), iterazione di Newton $iNewton", nCS, time, IC; ff, di, deta)
    eta .= eta .- deta                                   # correzione di Newton
end
```

```julia
@inline function AREA_SLOPE(data, ys, first_row, last_row, k, eta)
    lo = first_row[k]; hi = first_row[k+1] - 1
    eta < ys[lo] && return 0.0                           # sotto la prima quota l'area è costante
    r = last_row[k]                                      # riga trovata da READ_VALUES
    r == hi && return hi > lo ? (data[3,hi] - data[3,hi-1])/(ys[hi] - ys[hi-1]) : data[4,hi]   # oltre l'ultima
    return data[4,r]
end
```

**Quando si ferma.** Il Newton si ferma quando la norma del residuo scende sotto `TOL_NEWTON = 1e-9` m², oppure
quando è già sotto 1e-6 e non diminuisce più (si è arrivati al limite dell'arrotondamento); al massimo 100
iterazioni. Di solito bastano 2-3 iterazioni. (Prima la soglia era 1e-14, mai raggiunta: ogni passo faceva 100
iterazioni.)

L'**algoritmo di Thomas** è l'eliminazione di Gauss specializzata per matrici tridiagonali: costa un numero
di operazioni proporzionale al numero di sezioni.

```julia
function THOMAS_ALGORITHM!(imax, aa, cc, di, ff, deta)
    cn = Vector{Float64}(undef, imax); fn = Vector{Float64}(undef, imax)
    cn[1] = cc[1]/di[1]
    fn[1] = ff[1]/di[1]
    for i in 2:imax                          # andata: elimina la diagonale inferiore
        gn = di[i] - cn[i-1]*aa[i]
        cn[i] = cc[i]/gn
        fn[i] = (ff[i] - aa[i]*fn[i-1])/gn
    end
    deta[imax] = fn[imax]
    for i in (imax-1):-1:1                   # ritorno: sostituzione all'indietro
        deta[i] = fn[i] - cn[i]*deta[i+1]
    end
    return deta
end
```

> **Approfondimento (PDF):** [12 Newton + Thomas](approfondimenti/12_newton_thomas.pdf)

### 10.8 Le nuove portate

Con i livelli nuovi si calcolano le portate alle interfacce, con la formula del §10.4:

```julia
q[1] = qstar[1]
q[n+1] = qstar[n+1]
for i in 2:n
    q[i] = (qstar[i] - g*A_int[i]*dt/dx_b[i-1]*(eta[i]-eta[i-1]))/(1.0 + dt*γ[i])
end
for p in ponti
    q[p.m+1] = Q_HQ(p.hq, eta[p.m])[1]                   # sull'interfaccia del ponte: la scala (§10.12)
end
CHECK_NAN("aggiornamento delle portate ($(c.nome))", nCS, time, IC; q)
```

### 10.9 Avanzamento, salvataggio e aggiornamento delle tabelle

I risultati non si salvano a ogni passo ma **ogni `dt_output` secondi** di tempo simulato (riga 17 di
`settings.txt`, predefinito 900 s): il passo viene accorciato per arrivare esattamente agli istanti di
salvataggio `t_out` (§10.2). Lo stato iniziale, quello di fine riempimento e quello finale si salvano sempre.

```julia
time  += dt
abs(time - t_out) < 1e-6 && (time = t_out)   # arrotondamento: istante di salvataggio raggiunto
t_tot += dt                                  # tempo dall'inizio, riempimento compreso
nCS   += 1
...
if time >= t_out                             # salvataggio: IC_* nel riempimento, gli altri dopo
    for c in canali; WRITE_OUTPUT!(c, time, IC); end
    t_scritto = time
    t_out    += dt_output
end
# area, β, attrito, larghezza e raggio idraulico ai nuovi livelli, per il passo successivo
for c in canali, i in 1:c.imax
    sec = READ_VALUES(data_depth, ys, first_row, last_row, c.sez[i], c.a.eta[i])
    c.a.A_b[i] = sec.A; c.a.β_b[i] = sec.β; c.a.den_γ_b[i] = sec.den; c.a.b[i] = sec.w; c.a.rh_b[i] = sec.rh
end
```

`WRITE_OUTPUT!` (`Source/writing.jl`) scrive una riga in ognuno dei cinque file del canale (portate, tempo, livelli,
tiranti, scambio laterale). I file sono aperti una volta sola da `INIT_OUTPUT` e chiusi alla fine da
`CLOSE_OUTPUT!`; dopo ogni scrittura si fa il flush, così i file sono completi anche se la simulazione si interrompe.

> **Approfondimento (PDF):** [13 Portate, salvataggio, tabelle](approfondimenti/13_portate_salvataggio_tabelle.pdf)

### 10.10 Il controllo dei NaN

Dopo ogni fase delicata `CHECK_NAN` controlla i vettori appena calcolati. Se trova un NaN ferma il programma
indicando fase, passo, tempo e posizioni:

```julia
function CHECK_NAN(fase, nCS, time, IC; vettori...)
    for (nome, v) in vettori
        idx = findall(isnan, v)
        if !isempty(idx)
            error("NaN in $nome dopo $fase: passo $nCS (" * (IC == 1 ? "condizioni iniziali" : "simulazione") *
                  "), t = $time s, posizioni $(idx[1:min(end,10)]) ($(length(idx)) in totale)")
        end
    end
end
```

> **Approfondimento (PDF):** [14 Il controllo dei NaN](approfondimenti/14_controllo_nan.pdf)

### 10.11 Il ramo secondario: due canali

Il Brenta Vecchio si stacca dal Brenta tra B13200 e B13250 e vi rientra in B16100. Nel modello è un **secondo
canale**, risolto con lo stesso schema del principale. Si attiva con la riga 16 di `settings.txt`, che punta a un
file del ramo:

```
nome,asta,sezione_diversione,sezione_rientro,portata_portata
BrentaVecchio,V,B13250,B16100,input/hq_relations/qq_diversione.csv
```

- `READ_BRANCH` (`module.jl`) legge il file e `topologia_sezioni.csv` (accanto alla geometria): le sezioni del ramo
  sono quelle con asta `V` e devono essere le ultime (678-738); tutte le altre formano il principale. Diversione
  e rientro sono nomi di sezioni del principale (266 e 323).
- Ogni canale è una `struct Canale` con il nome, i numeri delle sue sezioni (`sez`), i suoi vettori (`a`, da
  `ALLOCATE_ARRAYS!`), pendenze, argini, sorgenti (`Q_aff`, `Q_lat`, `Q_ext`) e file di uscita. `NEW_CHANNEL` lo crea
  e costruisce la sua griglia.
- **Monte del ramo**: la portata della curva portata-portata `qq_diversione.csv` (portata del Brenta a monte della
  diversione → portata del ramo) per la portata del principale sull'interfaccia a monte della cella di diversione,
  al passo precedente (`INTERP_QQ`, interpolazione lineare; oltre l'ultimo punto la stessa frazione).
- **Valle del ramo**: uscita di moto uniforme come il principale; quello che esce entra nel principale nella cella
  di rientro, nello stesso passo ("valle trasparente").
- Nel principale diversione e rientro sono sorgenti nella continuità (`Q_ext`, §10.6): `−Q_div` nella cella di
  diversione, `+` l'uscita del ramo in quella di rientro.
- A ogni passo il `dt` è comune ai due canali (§10.2) e si risolve **prima il ramo, poi il principale**, anche nel
  riempimento. Le celle di diversione e di rientro non scambiano con la piana.
- Gli output del ramo vanno in `<cartella della riga 5>/ramo/`. Senza ramo (riga 16 `nessuno`) c'è un solo canale
  con tutte le sezioni.

### 10.12 I ponti: condizioni al contorno interne

Un ponte che va in pressione, o che restringe molto la sezione, fissa il livello a monte in funzione della portata
che passa: è la sua **scala di deflusso**. Nel modello 2D di riferimento i ponti sono condizioni al contorno
interne (`hqrelation_linked`): il dominio è tagliato tra una nodestring di monte e una di valle, e la portata che
passa è quella della scala al livello della nodestring di monte. Il 1D fa lo stesso su un'interfaccia.

**Dove.** Il file dei ponti (riga 18 di `settings.txt`) ha una riga per ponte:

```
nome,sezione_monte,scala_di_deflusso
P13,B03850,input/hq_relations/hq_P13_cervia_dtm.csv
P17,B07050,input/hq_relations/hq_P17_dtm.csv
...
```

Il ponte sta sull'interfaccia tra la sezione `sezione_monte` (cella `m`) e la successiva (cella `m+1`) del canale
principale. Le sezioni di `input/ponti/ponti_brenta_completo.csv` sono quelle più vicine alle nodestring dei ponti
nella mesh 2D (entro 2-18 m). La scala è un file `quota [m s.l.m.], portata [m³/s]` senza intestazione.

**La scala** (`READ_HQ`, `Source/ponti.jl`). I punti vengono ordinati per portata; quelli con quota non crescente
vengono tolti (il Newton ha bisogno di una portata che cresca con il livello) e stampati all'avvio; si aggiunge il
punto a portata nulla alla quota del talweg della sezione di monte. `Q_HQ` dà la portata e la sua derivata:

```julia
@inline function Q_HQ(hq, eta)
    z = hq.z; Q = hq.Q; n = length(z)
    eta <= z[1] && return (Q[1], (Q[2] - Q[1])/(z[2] - z[1]))
    j = eta >= z[n] ? n - 1 : searchsortedlast(z, eta)    # oltre l'ultimo punto: ultimo tratto
    s = (Q[j+1] - Q[j])/(z[j+1] - z[j])
    return (Q[j] + s*(eta - z[j]), s)                     # portata e dQ/dη
end
```

**Nel passo.** Sull'interfaccia del ponte non si risolve la quantità di moto: la portata è

```
Q_ponte = Q_hq(η_m^(n+1))
```

calcolata con il livello **nuovo** della sezione di monte, cioè dentro il Newton (implicita). In pratica:

1. dopo aver costruito il sistema (§10.5) si toglie dalle continuità delle celle `m` e `m+1` tutto quello che
   veniva dalla quantità di moto su quell'interfaccia: il termine con `qstar` nel termine noto e l'accoppiamento
   lineare tra `η_m` e `η_m+1`:

   ```julia
   for p in ponti
       m = p.m; k = m + 1
       rhs[m]   += dt/dx_int[m]  *qstar[k]/(1 + dt*γ[k])
       rhs[m+1] -= dt/dx_int[m+1]*qstar[k]/(1 + dt*γ[k])
       bb[m]   += cc[m];   cc[m]   = 0.0
       bb[m+1] += aa[m+1]; aa[m+1] = 0.0
   end
   ```

2. a ogni iterazione del Newton si aggiunge la portata del ponte, che esce dalla cella `m` ed entra nella `m+1`:

   ```julia
   jaa .= aa
   for p in ponti
       m = p.m
       Qb, dQb = Q_HQ(p.hq, eta[m])
       ff[m]   += dt/dx_int[m]*Qb;   di[m]    += dt/dx_int[m]*dQb      # residuo e diagonale della cella m
       ff[m+1] -= dt/dx_int[m+1]*Qb; jaa[m+1]  = -dt/dx_int[m+1]*dQb   # residuo e sottodiagonale della cella m+1
   end
   ```

   Il residuo della cella `m+1` dipende ora da `η_m` attraverso la scala: la sottodiagonale dello jacobiano non è
   più quella lineare `aa`, e per questo si passa a Thomas il vettore `jaa`. Il sistema resta tridiagonale;

3. alla fine `q[m+1] = Q_hq(η_m)` (§10.8).

La stessa portata esce da una cella ed entra nell'altra, quindi la massa si conserva. A monte del ponte il livello
segue la scala e da lì il rigurgito risale con l'attrito delle tabelle; a valle il livello viene dalla continuità e
dal tratto più a valle. Il ponte vale anche nel riempimento.

**Cosa non fa.** Nei 10-20 m prima del ponte il 2D ha una caduta del pelo libero (l'acqua accelera per entrare
nella luce del ponte), quindi nella sezione 1D di monte il 2D è più alto della scala (fino a 0,2-0,4 m). Il 1D dà
a tutta la cella il livello del ponte. Senza ponti (riga 18 `nessuno`) il codice dà gli stessi risultati di prima.

---

## 11. Passo 6: lo scambio laterale con la piana

Durante una piena l'acqua può superare gli argini e uscire nella piana, e in alcuni punti l'acqua della
piana rientra nel fiume. Il modello lo rappresenta con una portata laterale `Q_lat` per cella, positiva se
l'acqua entra e negativa se esce. Come gli affluenti, entra solo nella continuità ed è **esplicita** (usa i
livelli del passo precedente):

```julia
rhs[i] += dt/dx_int[i] * Q_lat[i]
```

La riga 10 di `settings.txt` sceglie come calcolarla.

### 11.1 `sfioro`: sfioro sugli argini (solo uscita)

Ogni argine superato fa uscire acqua secondo la formula dello stramazzo a parete grossa
(formula 16 di Siviglia, Stocchino e Colombini, ASCE 2009), applicata a tutta la lunghezza della cella:

```
q_l = Cd·√(2g·Y0³)     [m²/s],   Y0 = livello − quota dell'argine,   Cd = 0,385
```

```julia
@inline function FREE_OVERFLOW(eta, z_argine, Cd, g)
    Y0 = max(eta - z_argine, 0.0)
    return Cd*sqrt(2.0*g*Y0^3)
end

if scambio == :sfioro
    for c in canali, i in 1:c.imax
        c.Q_lat[i] = -(FREE_OVERFLOW(c.a.eta[i], c.argine_dx[i], Cd, g) + FREE_OVERFLOW(c.a.eta[i], c.argine_sx[i], Cd, g))*c.a.dx_int[i]
    end
```

(`Q_lat` entra poi nel termine noto dentro `SOLVE_CHANNEL!`, §10.6.)

Limite: l'acqua uscita non torna mai indietro. Nel 2D invece in molti punti rientra.

> **Approfondimento (PDF):** [15 Lo sfioro sugli argini](approfondimenti/15_sfioro_argini.pdf)

### 11.2 `tabella`: scambio dagli scalini 2D con il serbatoio della piana

**L'idea.** Le tabelle vengono da simulazioni 2D a portata costante ("scalini"). A moto permanente la portata
può cambiare lungo il fiume solo per lo scambio con la piana, quindi

```
ΔQ = Q della sezione − Q della sezione precedente
```

misurato negli scalini 2D è lo scambio del tratto, con il suo segno, in funzione del livello: negativo dove
l'acqua esce, positivo dove rientra. È la colonna 13 delle tabelle, e `READ_EXCHANGE` la legge come le altre
grandezze (ma oltre l'ultima quota non estrapola):

```julia
@inline function READ_EXCHANGE(data, ys, first_row, last_row, k, eta)
    lo = first_row[k]
    hi = first_row[k+1] - 1
    eta <= ys[lo] && return data[13,lo]
    eta >= ys[hi] && return data[13,hi]
    r = FIND_ROW(ys, lo, hi, eta, last_row[k])
    last_row[k] = r
    return data[13,r] + data[14,r]*(eta - ys[r])
end
```

**Il problema.** Usata così, la tabella fa crescere i rientri con il livello, e il livello cresce con i
rientri: il modello crea acqua e diverge. Nel 2D invece può rientrare solo l'acqua che prima è uscita.

**La soluzione: un serbatoio virtuale per la piana.** L'acqua che esce va in un serbatoio unico per tutto il
tratto; i rientri sono quelli della tabella ma **limitati da quanto il serbatoio può restituire**, e ridotti
tutti della stessa frazione. Il serbatoio ha quattro parametri e un interruttore (righe 11-15):

| Parametro | Significato fisico | Effetto nel codice |
|---|---|---|
| soglia `V_soglia` [m³] | la piana deve riempirsi prima di restituire acqua | rientra solo il volume oltre la soglia |
| `T_piana` [h] | tempo con cui la piana restituisce | rientro al massimo `(V − soglia)/T_piana` |
| ritardo `tau_piana` [h] | tempo per attraversare la piana | l'acqua uscita arriva al serbatoio dopo `tau_piana` |
| rilascio lento `T_lento` [h] | la piana si svuota lentamente anche dopo la piena | la parte sotto la soglia torna al fiume in `T_lento` |
| serbatoio attivo `piana_attiva` (si/no) | la piana piena restituisce acqua anche quando il fiume cala | la parte oltre la soglia rientra al ritmo `(V − soglia)/T_piana` anche se la tabella non chiede rientri |

Il calcolo, a ogni passo:

```julia
elseif scambio == :tabella
    Q_esce    = 0.0        # portata uscente totale [m3/s]
    Q_rientro = 0.0        # rientro richiesto dalle tabelle [m3/s]
    for c in canali, i in 1:c.imax          # celle di diversione e rientro escluse (senza_scambio)
        c.Q_lat[i] = c.senza_scambio[i] ? 0.0 : READ_EXCHANGE(data_depth, ys, first_row, last_row, c.sez[i], c.a.eta[i])
        c.Q_lat[i] < 0.0 ? (Q_esce -= c.Q_lat[i]) : (Q_rientro += c.Q_lat[i])
    end
    if tau_piana > 0.0
        # con il ritardo è disponibile solo l'acqua uscita fino a tau_piana fa
        Vu_tot += dt*Q_esce
        push!(t_storia, t_tot + dt); push!(Vu_storia, Vu_tot)
        V_arrivato = VOLUME_AT(t_storia, Vu_storia, t_tot + dt - tau_piana)
        V_oltre    = max(V_arrivato - V_rientrato - V_soglia, 0.0)
        Q_disp     = T_piana > 0.0 ? min(V_oltre/T_piana, V_oltre/dt) : V_oltre/dt
        V_sotto    = clamp(V_arrivato - V_rientrato, 0.0, V_soglia)
    else
        V_oltre   = max(V_piana - V_soglia, 0.0)
        Q_disp    = T_piana > 0.0 ? min(V_oltre/T_piana, V_oltre/dt + Q_esce) : V_oltre/dt + Q_esce
        V_sotto   = clamp(V_piana, 0.0, V_soglia)
    end
    # frazione dei rientri richiesti che il serbatoio può restituire
    f_rientro = Q_rientro > 0.0 ? min(1.0, Q_disp/Q_rientro) : 0.0
    # rilascio lento della parte sotto la soglia
    Q_lento = T_lento > 0.0 ? min(V_sotto/T_lento, V_sotto/dt) : 0.0
    # serbatoio attivo: la parte di Q_disp che la tabella non chiede rientra comunque
    Q_extra = piana_attiva ? max(Q_disp - f_rientro*Q_rientro, 0.0) : 0.0
    for c in canali, i in 1:c.imax
        c.Q_lat[i] > 0.0 && (c.Q_lat[i] *= f_rientro)
        T_lento > 0.0 && (c.Q_lat[i] += Q_lento*c.w_rientro[i])
        piana_attiva  && (c.Q_lat[i] += Q_extra*c.w_rientro[i])
    end
    V_piana     += dt*(Q_esce - f_rientro*Q_rientro - Q_lento - Q_extra)
    V_rientrato += dt*f_rientro*Q_rientro + dt*Q_lento + dt*Q_extra
end
```

- `VOLUME_AT` interpola la storia del volume uscito per sapere quanto ne era uscito `tau_piana` secondi fa.
- Senza serbatoio attivo, dopo il colmo il livello scende, la tabella smette di chiedere rientri e l'acqua oltre
  la soglia resta ferma nel serbatoio: il 1D scende prima del 2D. Con il serbatoio attivo quell'acqua (`Q_extra`)
  rientra comunque al ritmo `Q_disp`.
- Il rilascio lento e il serbatoio attivo vanno nelle sezioni in cui la tabella prevede rientri, con pesi `w_rientro` proporzionali al
  ΔQ massimo positivo di ogni sezione (calcolati una volta all'inizio):

```julia
for c in canali
    c.w_rientro .= [c.senza_scambio[i] ? 0.0 : max(0.0, maximum(data_depth[13, first_row[k]:first_row[k+1]-1]))
                    for (i, k) in enumerate(c.sez)]
end
W_tot = sum(sum(c.w_rientro) for c in canali)       # il serbatoio è unico per tutti i canali
for c in canali; c.w_rientro ./= max(W_tot, 1e-12); end
```

- In ogni momento il serbatoio contiene esattamente l'acqua uscita e non ancora rientrata: il volume si
  conserva per costruzione (lo controlla `BILANCIO_DI_MASSA`, §12.2).

I valori dei parametri sono stati tarati sui quattro scenari fittizi confrontando con il 2D (soglia
150 000 m³, T 0,5 h, ritardo 1 h, rilascio lento 32 h, serbatoio attivo): codici, risultati e grafici sono in
`calibrazione_scambio/` con il suo `leggimi.md`.

> **Approfondimento (PDF):** [16 Lo scambio dalla tabella ΔQ](approfondimenti/16_scambio_tabella.pdf) · [17 Il serbatoio della piana](approfondimenti/17_serbatoio_della_piana.pdf)

### 11.3 `nessuno`

Nessuno scambio: l'acqua resta tutta nel canale.

---

## 12. Passo 7: fine del riempimento e bilancio di massa

### 12.1 Quando finisce il riempimento

Durante il riempimento (`IC == 1`) la portata di monte è costante. Si considera raggiunto l'equilibrio quando
valgono **tutte insieme** queste condizioni:

- sono passati almeno `T_assestamento = 3600` s;
- il livello è fermo: ogni `T_fermo = 1800` s si confronta con quello di inizio finestra, e deve essere
  cambiato meno di `tol_fermo = 0,1 m` in tutte le sezioni di tutti i canali;
- la portata in uscita dal principale è uguale a quella entrata (monte + affluenti + scambio) entro lo 0,1%
  (diversione e rientro del ramo si annullano).

Prima si chiedeva anche che la portata non cambiasse più (`|q − qn| < 0,01 m³/s` in tutte le interfacce) e un livello
fermo entro 1 mm: sul Brenta completo non succedeva mai, per oscillazioni locali e per una differenza fissa nelle celle
degli affluenti, e il riempimento non finiva.

```julia
if IC == 1
    if time - t_fermo >= T_fermo                      # finestra di controllo del livello
        fermo = true
        for c in canali
            for i in 1:c.imax
                abs(c.a.eta[i] - c.eta_fermo[i]) >= tol_fermo && (fermo = false)
            end
            c.eta_fermo .= c.a.eta
        end
        t_fermo = time
    end
    Q_in_tot = P.a.q[1] + Q_aff_tot + Q_lat_tot
    if time >= T_assestamento && fermo && abs(Q_in_tot - P.a.q[P.imax+1]) < 1e-3*Q_in_tot
        println("Condizioni iniziali raggiunte al tempo: ", nCS, ", time = ", time)
        B_iniziale = sum(sum(c.a.A_b .* c.a.dx_int) for c in canali)   # volume in alveo all'inizio della simulazione
        ...                                           # ultimo stato del riempimento in IC_*, stato iniziale
        IC   = 0                                      # inizia la simulazione vera
        nCS  = 1
        time = 0.0
    end
end
```

Da quel momento il tempo riparte da zero e la portata di monte segue l'idrogramma.

> **Approfondimento (PDF):** [18 La fine del riempimento](approfondimenti/18_fine_riempimento.pdf)

### 12.2 Il controllo del bilancio di massa

Durante la simulazione il modello somma, passo per passo, i volumi entrati e usciti:

```julia
B_lat_tutto += dt*Q_lat_tot                      # scambio con la piana, riempimento compreso
if IC == 0
    B_monte += dt*P.a.q[1]; B_valle += dt*P.a.q[P.imax+1]; B_aff += dt*Q_aff_tot; B_lat += dt*Q_lat_tot
end
```

Alla fine `BILANCIO_DI_MASSA` (`Source/writing.jl`) verifica che l'acqua si sia conservata:

```
errore = (volume in alveo alla fine − volume all'inizio) − (entrato da monte − uscito a valle + affluenti + scambio)
```

Il volume in alveo è la somma delle aree delle tabelle per la lunghezza delle celle, in tutti i canali (diversione
e rientro del ramo sono scambi interni e si annullano). Il risultato è stampato e scritto in `bilancio.txt` come
colonna di termini con il loro segno, la cui somma deve essere zero; oltre lo 0,1% compare un avviso. Con lo
scambio `tabella` si controlla anche che il serbatoio della piana contenga esattamente l'acqua uscita e non ancora
rientrata. Esempio (`output/vaia`, Vaia sul Brenta completo):

```
Bilancio di massa della simulazione (dal termine del riempimento alla fine), volumi in m3
Somma di tutti i termini con il loro segno (deve essere zero):
           +375274.7   volume in alveo a fine riempimento
          +1559788.5   entrato da monte
         -42711241.1   uscito a valle
         +41279604.8   entrato dagli affluenti
                +0.0   scambio con la piana (+ entra, − esce)
           -503426.9   volume in alveo alla fine
  ------------------
                +0.000 somma = errore del bilancio (1.20e-13 del volume da monte)
```

> **Approfondimento (PDF):** [19 Il bilancio di massa](approfondimenti/19_bilancio_di_massa.pdf)

---

## 13. I file di uscita

Nella cartella della riga 5 (quelli del ramo in `ramo/`), separati da spazi, una riga ogni `dt_output` secondi di
tempo simulato (riga 17), più lo stato iniziale e quello finale:

| File | Contenuto | Valori per riga |
|---|---|---|
| `Q.csv` | portate alle interfacce [m³/s] | imax+1 (l'ultimo è l'uscita) |
| `eta.csv` | livelli nelle sezioni [m s.l.m.] | imax |
| `h.csv` | tiranti nelle sezioni [m] | imax |
| `Q_lat.csv` | scambio con la piana per sezione [m³/s] (+ entra, − esce) | imax |
| `time.csv` | tempo [s] | 1 |
| `IC_*.csv` | gli stessi file per il riempimento | |
| `bilancio.txt` | bilancio di massa della simulazione | |

> **Approfondimento (PDF):** [20 I file di uscita](approfondimenti/20_file_di_uscita.pdf)

---

## 14. Da dove vengono le tabelle: `calcolo_tabelle_daBM`

**Lo script non è più nel repository** (da `9a39823` la costruzione delle tabelle è un processo indipendente):
qui si descrive com'era per il Test_Brenta. Le tabelle del Brenta completo in uso (`Brenta_completo_40_20h_EN`) hanno
la geometria calcolata con il metodo di Engelund e Ks = 30 costante (§7.4).

Lo script `calcolo_tabelle_daBM/src/main.jl` costruiva le tabelle dai risultati del modello 2D a scalini di
portata (una simulazione 2D in cui la portata in ingresso sale a gradini, ciascuno tenuto fino a regime).
Per ogni sezione e per ogni scalino legge dal 2D livello medio, area bagnata, larghezza e portata, e calcola:

- il raggio idraulico `RH = Ω/W`;
- la pendenza del pelo libero `iWSE` tra la sezione a monte e quella a valle (differenze centrate);
- il **Ks equivalente** della sezione, cioè quello che con la formula di Manning dà la portata del 2D:

```julia
function Ks_equivalent(Q, Ω, RH, iWSE)
    (iWSE > 0.0 && Ω > 0.0) || return NaN
    return sqrt( Q^2 / ((Ω * cbrt(RH)^2 )^2 * iWSE) )
end
jden = @. Ks^2 * cbrt(RH)^4 / g
```

- β (1, oppure calcolato dalle velocità del 2D);
- **ΔQ**, la differenza di portata con la sezione precedente allo stesso scalino:

```julia
function discharge_difference(Q, wet)
    ΔQ = zeros(size(Q))
    for j in 2:size(Q, 2), k in axes(Q, 1)
        (wet[k, j] && wet[k, j-1]) && (ΔQ[k, j] = Q[k, j] - Q[k, j-1])
    end
    return ΔQ
end
```

- le colonne delle derivate `_s` per l'interpolazione.

Nell'ultima sezione `jden` è ricavato con la pendenza usata dal modello per la condizione di valle, così la
portata in uscita segue la scala di deflusso del 2D. Le tabelle sono scritte direttamente in
`input/geometria/Test_Brenta/<caso>/`. Dettagli in `CLAUDE.md`, "Costruzione delle tabelle".

> **Approfondimento (PDF):** [21 La costruzione delle tabelle](approfondimenti/21_costruzione_tabelle.pdf)

---

## 15. Strumenti per grafici e confronti

Gli strumenti di `strumenti/` sono stati scritti per il Test_Brenta: leggono solo il canale principale, non
conoscono ramo e ponti, e i loro esempi usano cartelle che non sono più nel repository. Per il Brenta completo i
grafici di `output/vaia/grafici/` (GIF della piena 1D e 2D, confronto con e senza ponti) sono stati fatti con script
che stanno fuori dal repository.

Tutti si lanciano dalla cartella del progetto e scrivono in `<cartella dei risultati>/grafici`. Leggono
tabelle e geometria dalle righe 1-2 di `settings.txt`, che devono essere quelle della simulazione analizzata.

| N. | Grafico | Script |
|---|---|---|
| 1-6 | condizioni iniziali, idrogrammi, tiranti, profili, estrapolazione, mappe | `grafici_simulazione.jl` |
| 7-8 | confronto con il 2D in S6000, colmo lungo il tratto | `confronto_reference.jl` |
| 9 | animazione della piena 1D e 2D | `animazioni_2D.jl` |
| 10-11 | riempimento | `grafici_spinup.jl` |
| 12-13 | tirante e portata nelle sezioni, 1D e 2D | `confronto_valle.jl` |
| 14 | errore del tirante sezione per sezione | `errore_tirante_sezioni.jl` |
| 15 | conservazione del volume | `grafico_volumi.jl` |

Esempi:

```bash
julia --project=. strumenti/grafici_simulazione.jl output/Volume_in_out/fittizio_1 input/idrogrammi/fittizio_1/piena.csv
julia --project=. strumenti/confronto_reference.jl output/Volume_in_out/fittizio_1 reference/ns_50_fittizio_1_discharge.csv
julia --project=. strumenti/grafico_volumi.jl      output/Volume_in_out/fittizio_1
```

L'elenco completo dei comandi è in `CLAUDE.md`, "Come si usa".

---

## 16. Glossario delle variabili

| Variabile | Dove sta | Significato |
|---|---|---|
| `imax` | — | numero di sezioni (tutti i canali) |
| `canali`, `P`, `V` | — | i canali nell'ordine in cui si risolvono; il principale; il ramo |
| `c.sez`, `c.imax`, `n` | canale | numeri globali delle sezioni del canale, loro numero |
| `Q_ext` | sezioni | scambi con l'altro canale: diversione (−) e rientro del ramo (+) [m³/s] |
| `Q_div`, `sez_div`, `sez_rientro` | — | portata della diversione, celle di diversione e di rientro nel principale |
| `ponti`, `jaa` | — | ponti (cella di monte `m` e scala `hq`); sottodiagonale dello jacobiano con i ponti |
| `dt_output`, `t_out` | — | intervallo di salvataggio, prossimo istante di salvataggio |
| `eta` | sezioni | livello del pelo libero [m s.l.m.] |
| `q` | interfacce | portata [m³/s]; `q[1]` ingresso, `q[imax+1]` uscita |
| `qn` | interfacce | portata del passo precedente |
| `qstar` | interfacce | portata provvisoria (solo convezione) |
| `A_b`, `β_b`, `den_γ_b`, `rh_b` | sezioni | area, β, `jden`, raggio idraulico dalle tabelle |
| `A_int`, `β_int`, `den_γ_int`, `rh_int` | interfacce | gli stessi alle interfacce (area upwind nel riempimento e media dopo, attrito upwind, β e Rh medie) |
| `uf` | interfacce | velocità `q/A` |
| `smax` | interfacce | velocità di propagazione per il flusso di Rusanov |
| `γ` | interfacce | coefficiente d'attrito `|u|/jden` [1/s] |
| `A_int_g` | interfacce | `A_int/(1 + dt·γ)` |
| `aa`, `bb`, `cc`, `di` | sezioni | diagonali del sistema tridiagonale |
| `rhs`, `ff`, `deta` | sezioni | termine noto, residuo di Newton, correzione dei livelli |
| `bx`, `x_b`, `b_min` | sezioni | pendenza locale, ascissa, talweg |
| `dx_b`, `dx_int` | — | distanza tra sezioni, lunghezza delle celle |
| `data_depth`, `ys` | — | tabelle trasposte, quote del pelo libero delle tabelle |
| `first_row`, `last_row` | sezioni | prima riga di ogni tabella, ultima riga usata |
| `Q_aff`, `Q_lat` | sezioni | affluenti, scambio con la piana [m³/s] |
| `V_piana`, `V_rientrato`, `Vu_tot` | — | serbatoio della piana: contenuto, rientrato, uscito [m³] |
| `IC` | — | 1 durante il riempimento, 0 durante la simulazione |
| `time`, `t_tot`, `dt`, `nCS` | — | tempo (riparte da 0 dopo il riempimento), tempo totale, passo, contatore dei passi |
| `B_*` | — | volumi del bilancio di massa |

---

## 17. Limiti noti

I limiti principali, discussi in dettaglio in `CLAUDE.md` ("Problemi aperti"):

- sul Brenta completo il colmo 1D di Vaia è più alto del 2D (in media circa 7 m³/s, di più verso valle) e la piena
  arriva prima;
- le tabelle in uso hanno **Ks = 30 costante**: è una scelta per avere una simulazione stabile, non una taratura.
  Con il Ks equivalente ricavato dal 2D livello per livello, dove `jden` salta molto tra righe vicine l'attrito
  esplicito nel termine `γ = |u|/jden` fa oscillare la soluzione (per esempio in B13100 e B29300);
- i **ponti** non riproducono la caduta del pelo libero nei 10-20 m prima della luce, e ci sono solo nel canale
  principale;
- lo scambio con la piana usa **un solo serbatoio** per tutto il tratto, con parametri tarati sul Test_Brenta;
- gli affluenti entrano solo nella continuità e non sono ancora stati provati insieme allo scambio con la
  piana;
- il **Ks equivalente** delle tabelle del Test_Brenta era ricavato dalla pendenza del pelo libero senza l'altezza
  cinetica: lasciava scarti di 1-2 cm nei livelli;
- `THOMAS_ALGORITHM!` alloca due vettori a ogni chiamata: c'è margine per rendere il codice più veloce.
