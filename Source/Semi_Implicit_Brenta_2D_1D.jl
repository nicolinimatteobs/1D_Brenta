# Solutore semi-implicito del canale principale e, se la riga 16 di settings.txt indica un file del ramo, di un ramo
# secondario (il Brenta Vecchio, che si stacca dal Brenta e vi rientra più a valle). Il passo temporale di un canale è
# scritto come funzione (INTERFACES! e SOLVE_CHANNEL!): a ogni passo si calcola un dt comune ai canali e si risolve
# prima il ramo e poi il principale, con lo stesso schema. Il ramo:
#   - riceve da monte la portata della curva portata-portata del file del ramo, calcolata con la portata del principale
#     sull'interfaccia a monte della sezione di diversione al passo precedente; il principale la perde in quella cella;
#   - a valle ha l'uscita di moto uniforme, come il principale, e tutto quello che esce rientra nel principale nella
#     cella di rientro (valle trasparente), nello stesso passo.
# Le due portate scambiate entrano nella sola continuità del principale, come gli affluenti. Senza ramo il solutore
# è quello di prima, con un solo canale fatto da tutte le sezioni.

# Tolleranza del ciclo di Newton sui livelli: norma del residuo della continuità [m2]
const TOL_NEWTON = 1e-9

# Un canale: le sue sezioni (numeri globali, righe delle tabelle e della geometria), gli array dello schema e le sorgenti
mutable struct Canale{T<:NamedTuple, O<:NamedTuple}
    nome::String
    sez::Vector{Int}          # numero globale delle sezioni
    imax::Int
    a::T                      # array di ALLOCATE_ARRAYS!
    bx::Vector{Float64}; b_min::Vector{Float64}
    argine_dx::Vector{Float64}; argine_sx::Vector{Float64}
    dx::Float64               # lunghezza minima, per il passo temporale
    Q_aff::Vector{Float64}    # affluenti per cella [m3/s]
    Q_lat::Vector{Float64}    # scambio laterale con la piana per cella [m3/s]: positivo se entra, negativo se esce
    Q_ext::Vector{Float64}    # scambi con l'altro canale per cella [m3/s] (diversione e rientro del ramo)
    senza_scambio::BitVector  # celle senza scambio con la piana (diversione e rientro del ramo)
    w_rientro::Vector{Float64}
    eta_fermo::Vector{Float64}
    out::O                    # file di output
    amax::Float64             # velocità d'onda massima del passo
end

function NEW_CHANNEL(nome, sez, geo, out_dir)
    n = length(sez)
    a = ALLOCATE_ARRAYS!(n)
    x_b = collect(geo.x_b[sez])
    SPATIAL_DOMAIN!(n, x_b, a.dx_b, a.x_int, a.dx_int)
    return Canale(nome, collect(sez), n, a, collect(geo.bx[sez]), collect(geo.b_min[sez]),
                  collect(geo.argine_dx[sez]), collect(geo.argine_sx[sez]),
                  min(minimum(a.dx_b), minimum(a.dx_int)), zeros(n), zeros(n), zeros(n), falses(n), zeros(n), zeros(n),
                  INIT_OUTPUT(out_dir), 0.0)
end

# Portate degli affluenti sulle celle del canale c: TRIBUTARY_INFLOW! con le sezioni locali, solo per gli affluenti
# che sboccano in questo canale (le celle in più degli affluenti grandi non escono dal canale)
function CHANNEL_TRIBUTARIES!(c, Qj, sez_aff, semi_aff, ncel_aff)
    c.Q_aff .= 0.0
    @inbounds for j in eachindex(Qj)
        sez_aff[j] in c.sez || continue
        s = sez_aff[j] - c.sez[1] + 1
        for i in max(1, s - semi_aff[j]):min(c.imax, s + semi_aff[j])
            c.Q_aff[i] += Qj[j] / ncel_aff[j]
        end
    end
    return c.Q_aff
end

# Area, β, attrito e raggio idraulico delle sezioni del canale al livello attuale
function CHANNEL_GEOMETRY!(c, data_depth, ys, first_row, last_row)
    a = c.a
    @inbounds for i in 1:c.imax
        sec = READ_VALUES(data_depth, ys, first_row, last_row, c.sez[i], a.eta[i])
        a.A_b[i] = sec.A; a.β_b[i] = sec.β; a.den_γ_b[i] = sec.den; a.rh_b[i] = sec.rh
    end
end

# Prima parte del passo: grandezze alle interfacce e velocità d'onda massima (c.amax).
# IC == 1 durante il riempimento, 0 durante la simulazione (cambia il calcolo dell'area alle interfacce)
@views function INTERFACES!(c, tol, IC)
    a = c.a; n = c.imax
    a.A_int[1]     = a.A_b[1]
    a.β_int[1]     = a.β_b[1]
    a.den_γ_int[1] = a.den_γ_b[1]
    a.rh_int[1]    = a.rh_b[1]

    a.A_int[n+1]     = a.A_b[n]
    a.β_int[n+1]     = a.β_b[n]
    a.den_γ_int[n+1] = a.den_γ_b[n]
    a.rh_int[n+1]    = a.rh_b[n]

    a.uf[1]   = a.q[1] * a.A_int[1]/(a.A_int[1]^2 + tol)
    a.smax[1] = abs(a.β_int[1] * a.uf[1])

    a.uf[n+1]   = a.q[n+1] * a.A_int[n+1]/(a.A_int[n+1]^2 + tol)
    a.smax[n+1] = abs(a.β_int[n+1] * a.uf[n+1])
    @inbounds @simd for i in 2:n

        # Area: upwind (dalla cella a monte) solo durante il riempimento, così una cella non cede più acqua di
        # quanta ne ha; durante la simulazione media delle due celle. Con l'upwind anche in simulazione, nel tratto
        # ripido a gradini (sezioni 260-320) con passi oltre ~7 s nasceva un'instabilità che svuotava le celle
        # (tiranti negativi, portate di migliaia di m3/s); con la media la simulazione è stabile anche con dtmax 60 s
        a.A_int[i]     = IC == 1 ? (a.q[i] >= 0.0 ? a.A_b[i-1] : a.A_b[i]) : 0.5 * (a.A_b[i] + a.A_b[i-1])
        a.β_int[i]     = 0.5 * (a.β_b[i] + a.β_b[i-1])
        # Attrito upwind (dalla cella a monte), in entrambe le fasi. Evita il dente di sega a monte degli
        # affluenti quando le celle sono molto più lunghe del tratto in cui il livello torna al moto uniforme
        # (circa dx > 0,6*y/S). Non mediarlo in simulazione: con la media la prima cella del ramo (ingresso della
        # diversione, poco profonda e ripida) riceve l'attrito basso della cella a valle, si svuota e va sotto il fondo
        a.den_γ_int[i] = a.q[i] >= 0.0 ? a.den_γ_b[i-1] : a.den_γ_b[i]
        a.rh_int[i]    = 0.5 * (a.rh_b[i] + a.rh_b[i-1])

        a.uf[i]   = a.q[i] * a.A_int[i]/(a.A_int[i]^2 + tol)
        a.smax[i] = abs(a.β_int[i] * a.uf[i])

    end
    c.amax = maximum(a.smax)
end

# Seconda parte del passo per il canale c: convezione (qstar), termine noto con le sorgenti (affluenti, scambio con la
# piana, scambi con l'altro canale), Newton sui livelli con Thomas, portate finali. Q_monte è la portata in ingresso.
# ponti: condizioni al contorno interne del canale (READ_BRIDGES); jaa: vettore di appoggio per la diagonale inferiore
# dello jacobiano, che con i ponti è diversa da quella lineare aa
@views function SOLVE_CHANNEL!(c, Q_monte, dt, tol, g, data_depth, ys, first_row, last_row,
                               con_affluenti, scambio, con_ramo, nCS, time, IC; ponti = (), jaa = c.a.aa)
    a = c.a; n = c.imax
    @inbounds @simd for i in 1:n+1
        if i == 1
            a.qstar[i] = Q_monte
        elseif i == n+1
            # Uscita: moto uniforme con l'attrito della tabella dell'ultima sezione (jden) e la sua
            # pendenza locale. In calcolo_tabelle_daBM il jden dell'ultima sezione è ricavato proprio con
            # questa pendenza, quindi la portata in uscita segue la scala di deflusso degli scalini 2D.
            # Prima si usava Manning con un Ks unico letto da settings.txt (riga tolta):
            #uout = Ks*sqrt(abs(bx[imax]))*(rh_int[i]+tol)^exp_dt
            #qstar[i] = A_int[i]*uout
            a.qstar[i] = UNIFORM_DISCHARGE(a.A_int[i], a.den_γ_int[i], c.bx[n])
        else
            fp = 0.5*(a.β_int[i]*a.uf[i]*a.q[i] + a.β_int[i+1]*a.uf[i+1]*a.q[i+1]) - 0.5*2*max(a.smax[i], a.smax[i+1])*(a.q[i+1]-a.q[i])
            fm = 0.5*(a.β_int[i-1]*a.uf[i-1]*a.q[i-1] + a.β_int[i]*a.uf[i]*a.q[i]) - 0.5*2*max(a.smax[i-1], a.smax[i])*(a.q[i]-a.q[i-1])
            a.qstar[i] = a.q[i] - dt/a.dx_b[i-1]*(fp - fm)
        end
        a.γ[i]       = abs(a.uf[i])/(a.den_γ_int[i] + 1e-14)
        a.A_int_g[i] = a.A_int[i]/(1.0 + dt*a.γ[i])
    end
    CHECK_NAN("calcolo di qstar ($(c.nome))", nCS, time, IC; qstar = a.qstar, γ = a.γ, A_int_g = a.A_int_g)
    # --- Aggiornamento geometrie e preparazione RHS per Thomas ---
    a.A_bn .= a.A_b

    a.aa[1]  = 0.0
    a.cc[1]  = -g*dt^2/(a.dx_int[1]*a.dx_b[1])*a.A_int_g[2]
    a.bb[1]  = -a.aa[1] - a.cc[1]
    a.rhs[1] = a.A_bn[1] - dt/a.dx_int[1]*(a.qstar[2]/(1+dt*a.γ[2]) - a.qstar[1])
    a.aa[n]  = -g*dt^2/(a.dx_int[n]*a.dx_b[n-1])*a.A_int_g[n]
    a.cc[n]  = 0.0
    a.bb[n]  = -a.aa[n] - a.cc[n]
    a.rhs[n] = a.A_bn[n] - dt/a.dx_int[n]*(a.qstar[n+1] - a.qstar[n]/(1+dt*a.γ[n]))
    @inbounds @simd for i in 2:n-1

        a.aa[i]  = -g*dt^2/(a.dx_int[i]*a.dx_b[i-1])*a.A_int_g[i]
        a.cc[i]  = -g*dt^2/(a.dx_int[i]*a.dx_b[i])*a.A_int_g[i+1]
        a.bb[i]  = -a.aa[i] - a.cc[i]
        a.rhs[i] = a.A_bn[i] - dt/a.dx_int[i]*(a.qstar[i+1]/(1+dt*a.γ[i+1]) - a.qstar[i]/(1+dt*a.γ[i]))

    end

    # Sorgenti nella sola continuità, nell'ordine affluenti, scambio con la piana, scambi con l'altro canale
    if con_affluenti
        @inbounds for i in 1:n
            a.rhs[i] += dt/a.dx_int[i] * c.Q_aff[i]
        end
    end
    if scambio != :nessuno
        @inbounds for i in 1:n
            a.rhs[i] += dt/a.dx_int[i] * c.Q_lat[i]
        end
    end
    if con_ramo
        @inbounds for i in 1:n
            c.Q_ext[i] != 0.0 && (a.rhs[i] += dt/a.dx_int[i] * c.Q_ext[i])
        end
    end
    CHECK_NAN("termine noto e sorgenti ($(c.nome))", nCS, time, IC; rhs = a.rhs, aa = a.aa, cc = a.cc)

    # Ponti: sull'interfaccia k = m+1 tra la cella di monte m e la cella m+1 si toglie la portata della
    # quantità di moto (termine con qstar nel termine noto e accoppiamento lineare tra η_m e η_{m+1}); la portata
    # Q_hq(η_m) della scala entra nel Newton, nelle continuità delle due celle
    for p in ponti
        m = p.m; k = m + 1
        a.rhs[m]   += dt/a.dx_int[m]  *a.qstar[k]/(1 + dt*a.γ[k])
        a.rhs[m+1] -= dt/a.dx_int[m+1]*a.qstar[k]/(1 + dt*a.γ[k])
        a.bb[m]   += a.cc[m];   a.cc[m]   = 0.0
        a.bb[m+1] += a.aa[m+1]; a.aa[m+1] = 0.0
    end

    # --- Ciclo Newton ---
    res_prec = Inf
    @inbounds for iNewton in 1:100
        @inbounds for i in 1:n
            sec = READ_VALUES(data_depth, ys, first_row, last_row, c.sez[i], a.eta[i])
            a.A_bn[i] = sec.A
            a.dA[i]   = AREA_SLOPE(data_depth, ys, first_row, last_row, c.sez[i], a.eta[i])  # dΩ/dη = Ω_s della tabella (non W)

            if i == 1
                a.ff[i] = a.A_bn[i] + a.bb[i]*a.eta[i] + a.cc[i]*a.eta[i+1] - a.rhs[i]
            elseif i == n
                a.ff[i] = a.A_bn[i] + a.aa[i]*a.eta[i-1] + a.bb[i]*a.eta[i] - a.rhs[i]
            else
                a.ff[i] = a.A_bn[i] + a.aa[i]*a.eta[i-1] + a.bb[i]*a.eta[i] + a.cc[i]*a.eta[i+1] - a.rhs[i]
            end

            a.di[i] = a.dA[i] + a.bb[i]

            if a.rh_int[i] + a.rh_int[i+1] < 1e-3
                a.di[i] = 1.0
                a.ff[i] = 0.0
            end
        end
        isempty(ponti) || (jaa .= a.aa)
        for p in ponti
            m = p.m
            a.rh_int[m] + a.rh_int[m+1] < 1e-3 && continue
            Qb, dQb = Q_HQ(p.hq, a.eta[m])
            a.ff[m]   += dt/a.dx_int[m]*Qb;   a.di[m] += dt/a.dx_int[m]*dQb
            a.ff[m+1] -= dt/a.dx_int[m+1]*Qb; jaa[m+1] = -dt/a.dx_int[m+1]*dQb
        end
        res = sqrt(sum(abs2, a.ff))
        # Convergenza: residuo [m2] sotto TOL_NEWTON, oppure già piccolo e non più in diminuzione (limite
        # dell'arrotondamento, ~1e-12–1e-11). Prima la soglia era tol = 1e-14, mai raggiunta: ogni passo faceva
        # sempre 100 iterazioni, di cui 97 inutili (Newton converge in 2-3)
        (res < TOL_NEWTON || (res >= res_prec && res < 1e-6)) && break
        res_prec = res
        THOMAS_ALGORITHM!(n, isempty(ponti) ? a.aa : jaa, a.cc, a.di, a.ff, a.deta)
        CHECK_NAN("Thomas ($(c.nome)), iterazione di Newton $iNewton", nCS, time, IC; ff = a.ff, di = a.di, deta = a.deta)
        a.eta .= a.eta .- a.deta
    end
    # --- Aggiornamento portate finali ---
    a.q[1] = a.qstar[1]
    a.q[n+1] = a.qstar[n+1]
    @inbounds @simd for i in 2:n

        a.q[i] = (a.qstar[i] - g*a.A_int[i]*dt/a.dx_b[i-1]*(a.eta[i]-a.eta[i-1]))/(1.0 + dt*a.γ[i])

    end
    for p in ponti
        a.q[p.m+1] = Q_HQ(p.hq, a.eta[p.m])[1]
    end

    CHECK_NAN("aggiornamento delle portate ($(c.nome))", nCS, time, IC; q = a.q)
    return nothing
end

@views @inbounds function SEMI_IMPLICIT_BRENTA_2D_1D!()::Cint

    # --- INIZIALIZZAZIONE STRUTTURE ---
    params = INITIAL_SETTINGS!()

    # --- CREAZIONE ALIAS PER ACCEDERE AI CAMPI DELLE STRUCT ---
    @unpack imax, n_col, n_row, dtmax, Nmax, con_affluenti, scambio, V_soglia, T_piana, tau_piana, T_lento, piana_attiva,
            parametri_sezioni, local_slope, output_dir, time, aff_sez, aff_rit, ramo, dt_output = params
    con_ramo = ramo.attivo

    # --- CARICAMENTO DATI SEZIONI (tutte: principale e ramo) ---
    geo        = LOAD_GEOMETRY(local_slope, imax)
    data_depth = permutedims(LOAD_SECTION_TABLES(parametri_sezioni, n_row, n_col))
    first_row, last_row = SECTION_INDEX(data_depth)
    length(last_row) == imax || error("Le tabelle hanno $(length(last_row)) sezioni, la geometria ($local_slope) ne ha $imax")
    ys         = copy(data_depth[2, :])  # quote del pelo libero (colonna 2); copy: con @views sarebbe una vista

    # --- CANALI E FILE DI OUTPUT: il principale nella cartella della riga 5 di settings.txt, il ramo in <cartella>/ramo ---
    # Il principale ha le sezioni 1 … ramo.prima − 1 (tutte senza ramo), il ramo le sezioni ramo.prima … imax
    P = NEW_CHANNEL("principale", 1:ramo.prima-1, geo, output_dir)
    canali = [P]
    if con_ramo
        V = NEW_CHANNEL(ramo.nome, ramo.prima:imax, geo, joinpath(output_dir, "ramo"))
        pushfirst!(canali, V)          # a ogni passo prima il ramo, poi il principale
        qq = READ_QQ(ramo.file_qq)
        sez_div = ramo.sez_div; sez_rientro = ramo.sez_rientro
        println("Ramo secondario $(ramo.nome): sezioni $(ramo.prima)-$imax, diversione nella sezione $sez_div ",
                "(portata dell'interfaccia a monte, curva $(ramo.file_qq)), rientro nella sezione $sez_rientro")
    else
        V = P; qq = (Qm = [0.0, 1.0], Qv = [0.0, 0.0]); sez_div = 0; sez_rientro = 0   # non usati
    end

    # --- PONTI: condizioni al contorno interne con la scala di deflusso (riga 18 di settings.txt, ponti.jl) ---
    ponti = READ_BRIDGES(params.file_ponti, local_slope, geo.b_min, P.imax)
    jaa   = zeros(P.imax)

    # --- CARICAMENTO IDROGRAMMI ---
    hydro = LOAD_ALL_HYDROGRAPHS!(params)
    tend  = HYDROGRAPH_END_TIME(hydro)

    # --- IDROGRAMMA DI MONTE (tempi e portate) ---
    tk_monte      = hydro.monte.t;  Qk_monte = hydro.monte.Q
    nr_hydro      = length(tk_monte)  # Numero di righe dell'idrogramma di monte


    # ----- PARAMETRI PER RIEMPIMENTO ----
    # con_affluenti (riga 9 di settings.txt): se vero gli affluenti entrano nello stato iniziale,
    # nel riempimento e nella simulazione
    Qin_idro       = Qk_monte[1]  # Portata in ingresso iniziale
    Qin_IC_target  = Qin_idro    # Portata di monte durante il riempimento (prima dell'idrogramma)
    y_ini          = 0.0      # Tirante minimo iniziale [m] (si parte dal moto uniforme, ma non sotto y_ini)
    dt_riempimento = 5.0      # Passo massimo durante il riempimento [s]
    T_assestamento = 3600.0   # Durata minima del riempimento [s]
    T_fermo        = 1800.0   # Il livello deve restare fermo per almeno questo tempo [s] ...
    tol_fermo      = 0.1      # ... cioè cambiare meno di tol_fermo [m] in ogni sezione (sul Brenta completo
                              # con 1 mm il riempimento non si chiude per le oscillazioni locali)

    # Idrogrammi degli affluenti, nell'ordine del file della riga 4 di settings.txt (da monte a valle);
    # vuoti se gli affluenti sono spenti
    tk_aff   = [h.t for h in hydro.aff]
    Qk_aff   = [h.Q for h in hydro.aff]
    Q_aff_IC = [Qk[1] for Qk in Qk_aff]  # Portate degli affluenti nelle condizioni iniziali
    Q_aff_t  = zeros(length(Qk_aff))     # Portate degli affluenti al passo corrente (simulazione)

    # Sezioni di ingresso degli affluenti (numeri globali: possono stare nel principale o nel ramo): quelle indicate
    # nel file; dove manca, distribuite equamente lungo le sezioni secondo la posizione dell'affluente nel file
    n_aff   = length(Qk_aff)
    sez_aff = [aff_sez[k] > 0 ? aff_sez[k] : round(Int, k*imax/(n_aff + 1)) for k in 1:n_aff]

    # Gli affluenti con picco oltre Q_soglia_aff entrano su 3 sezioni (sez_aff e le due vicine, nello stesso canale),
    # con la portata divisa in parti uguali; gli altri entrano in una sola sezione
    Q_soglia_aff = 10.0  # [m3/s]
    Qmax_aff = maximum.(Qk_aff)
    semi_aff = [Q >= Q_soglia_aff ? 1 : 0 for Q in Qmax_aff]  # sezioni in più per lato
    ncel_aff = 2 .* semi_aff .+ 1                              # sezioni su cui entra ogni affluente
    any(>(0), aff_rit) && println("Affluenti con ritardo: ",
                                  join(["$(params.aff_nomi[j]) $(round(aff_rit[j]/60, digits = 1)) min" for j in 1:n_aff if aff_rit[j] > 0], ", "))


    nCS           = 1
    IC            = 1       # Indicatore condizioni iniziali attive
    g             = 9.81
    Q_div         = 0.0     # Portata della diversione verso il ramo [m3/s]


    # Stato iniziale dalle portate cumulate: la portata alle interfacce è quella di monte più gli
    # affluenti entrati a monte (se con_affluenti), e in ogni sezione il tirante è quello di moto
    # uniforme per la portata media della cella (almeno y_ini). L'attrito è quello delle tabelle (jden),
    # lo stesso usato dopo in moto vario. Gli affluenti entrano subito al primo valore, senza rampa:
    # il riempimento serve solo all'assestamento (rigurgiti nei tratti non prismatici, valle degli affluenti).
    # Con il ramo: prima il ramo, con la diversione data dalla portata del principale a monte della sezione di
    # diversione (monte più affluenti entrati prima), poi il principale, che la perde e riceve l'uscita del ramo
    function STATO_INIZIALE!(c, Q1)
        a = c.a
        con_affluenti && CHANNEL_TRIBUTARIES!(c, Q_aff_IC, sez_aff, semi_aff, ncel_aff)
        a.q[1] = Q1
        @inbounds for i in 1:c.imax
            a.q[i+1] = con_ramo ? a.q[i] + c.Q_aff[i] + c.Q_ext[i] : a.q[i] + c.Q_aff[i]
        end
        @inbounds for i in 1:c.imax
            a.eta[i] = UNIFORM_LEVEL(data_depth, ys, first_row, last_row, c.sez[i], 0.5*(a.q[i] + a.q[i+1]), c.bx[i]; y_min = y_ini)
        end
        c.Q_aff .= 0.0
    end
    if con_ramo
        con_affluenti && CHANNEL_TRIBUTARIES!(P, Q_aff_IC, sez_aff, semi_aff, ncel_aff)
        Q_div = INTERP_QQ(qq, Qin_IC_target + sum(P.Q_aff[1:sez_div-1]))
        STATO_INIZIALE!(V, Q_div)
        P.Q_ext[sez_div] = -Q_div; P.Q_ext[sez_rientro] = V.a.q[V.imax+1]
    end
    STATO_INIZIALE!(P, Qin_IC_target)
    # Alternativa: velo d'acqua costante di y_ini in tutte le sezioni
    #for c in canali; c.a.eta .= c.b_min .+ y_ini; end

    Cd    = 0.385        # Coefficiente di efflusso dello sfioro sugli argini (scambio = :sfioro)
    # Serbatoio virtuale della piana (scambio = :tabella), unico per tutti i canali. V_soglia [m3], T_piana [s],
    # tau_piana [s] e T_lento [s] vengono dalle righe 11-14 di settings.txt
    V_piana     = 0.0                 # Volume uscito e non ancora rientrato [m3]
    V_rientrato = 0.0                 # Volume rientrato dall'inizio [m3]
    Vu_tot      = 0.0                 # Volume uscito dall'inizio [m3]
    t_tot       = 0.0                 # Tempo dall'inizio, riempimento compreso (time riparte da 0) [s]
    t_storia    = [0.0]; Vu_storia = [0.0]   # Storia del volume uscito, per il ritardo
    # Le celle di diversione e di rientro del ramo non scambiano con la piana: lì la portata cambia per il ramo
    if con_ramo
        P.senza_scambio[sez_div] = true; P.senza_scambio[sez_rientro] = true
    end
    # Rilascio lento: la parte sotto la soglia torna al fiume in T_lento, nelle sezioni di rientro, con pesi
    # proporzionali al ΔQ massimo positivo della tabella di ogni sezione (somma 1 su tutti i canali)
    for c in canali
        c.w_rientro .= [c.senza_scambio[i] ? 0.0 : max(0.0, maximum(data_depth[13, first_row[k]:first_row[k+1]-1]))
                        for (i, k) in enumerate(c.sez)]
    end
    W_tot = sum(sum(c.w_rientro) for c in canali)
    for c in canali; c.w_rientro ./= max(W_tot, 1e-12); end

    # Bilancio di massa della simulazione (dopo il riempimento): volumi entrati da monte, usciti a valle,
    # entrati dagli affluenti e scambiati con la piana, e volume in alveo all'inizio [m3] (tutti i canali;
    # diversione e rientro del ramo sono scambi interni e si annullano)
    B_monte = 0.0; B_valle = 0.0; B_aff = 0.0; B_lat = 0.0; B_iniziale = 0.0
    B_lat_tutto = 0.0   # scambio netto con la piana dall'inizio, riempimento compreso (per il serbatoio)
    for c in canali; c.eta_fermo .= c.a.eta; end  # Livello all'inizio della finestra di controllo del riempimento
    t_fermo   = time       # Inizio della finestra
    fermo     = false      # true se nell'ultima finestra il livello è rimasto fermo

    for c in canali
        CHANNEL_GEOMETRY!(c, data_depth, ys, first_row, last_row)
        c.a.qn .= c.a.q  # Salva la portata precedente
    end

    # Output ogni dt_output secondi di tempo simulato (riga 17 di settings.txt): il passo viene accorciato per
    # arrivare esattamente agli istanti di salvataggio t_out. Prima riga: lo stato iniziale
    for c in canali; WRITE_OUTPUT!(c, time, IC); end
    t_out    = time + dt_output   # prossimo istante di salvataggio
    t_scritto = time              # ultimo istante salvato

    @time while nCS < Nmax

        for c in canali; c.a.qn .= c.a.q; end  # Salva la portata precedente

        if IC == 1
            CFL = 0.6
            tol = 1e-14
        else
            CFL = 0.95
            tol = 1e-14
        end

        # --- INTERPOLAZIONE PARAMETRI INTERNI E PASSO TEMPORALE (comune ai canali) ---
        for c in canali; INTERFACES!(c, tol, IC); end
        dt_lim = IC == 1 ? dt_riempimento : dtmax
        dt = dt_lim
        for c in canali
            dt = min(dt, CFL*c.dx/(2*c.amax + tol))
            CHECK_NAN("calcolo di dt ($(c.nome))", nCS, time, IC; dt, uf = c.a.uf, smax = c.a.smax)
        end
        dt = min(dt, t_out - time)   # non oltre il prossimo istante di salvataggio

        if time + dt >= tend
            dt = tend - time
        end
        if time >= tend
            break
        end

        # Portata di monte del principale: nel riempimento la prima dell'idrogramma, poi interpolata al tempo time + dt
        if IC == 1
            Qin = Qin_IC_target
        else
            Qin_idro = LAGRANGE_INTERPOLATION!(nr_hydro, tk_monte, Qk_monte, time, dt)
            Qin = Qin_idro
        end

        ####  AFFLUENTI (se con_affluenti)
        # Ogni affluente entra nella sezione sez_aff e, se ha portata alta, nelle due vicine, solo come
        # sorgente nella continuità: nel riempimento con la prima portata dell'idrogramma, in simulazione
        # con quella interpolata al tempo time + dt − ritardo (prima portata finché l'idrogramma non è arrivato)
        if con_affluenti
            if IC == 1
                for c in canali; CHANNEL_TRIBUTARIES!(c, Q_aff_IC, sez_aff, semi_aff, ncel_aff); end
            else
                for j in eachindex(Q_aff_t)
                    Q_aff_t[j] = DELAYED_INFLOW(tk_aff[j], Qk_aff[j], time, dt, aff_rit[j])
                end
                for c in canali; CHANNEL_TRIBUTARIES!(c, Q_aff_t, sez_aff, semi_aff, ncel_aff); end
            end
        end
        ####  FINE AFFLUENTI

        ####  SCAMBIO LATERALE CON LA PIANA (riga 10 di settings.txt)
        # Termine sorgente nella sola continuità, come gli affluenti, esplicito (quota eta del passo
        # precedente). Q_lat è positivo se l'acqua entra, negativo se esce.
        # - sfioro: sfioro libero, solo uscente, un contributo per ogni argine superato, lungo tutta la cella (dx_int);
        # - tabella: ΔQ della tabella della sezione (portata della sezione meno quella della precedente negli
        #   scalini 2D), entrante o uscente; sostituisce lo sfioro, che vi è già compreso. Le uscite sono
        #   quelle della tabella e finiscono in un serbatoio virtuale unico per tutto il tratto (la piana, anche per il ramo).
        #   I rientri sono quelli della tabella, ma limitati dal serbatoio e ridotti tutti della stessa
        #   frazione: senza limite crescono con il livello, che cresce con i rientri, e il modello crea acqua.
        #   Le celle di diversione e di rientro del ramo sono escluse (senza_scambio).
        #   Parametri (righe 11-14 di settings.txt):
        #     V_soglia  la piana trattiene i primi V_soglia m3 (si riempie): rientra solo il volume oltre;
        #     T_piana   tempo di svuotamento: rientro al massimo (V − V_soglia)/T_piana (0: tutto subito);
        #     tau_piana ritardo di percorrenza: l'acqua uscita arriva al serbatoio dopo tau_piana;
        #     T_lento   rilascio lento della parte sotto la soglia, in T_lento, sulle sezioni di rientro
        #               (anche quando la tabella non chiede rientri, es. nel ramo calante; 0: nessun rilascio);
        #   Riga 15, serbatoio attivo (piana_attiva): la parte oltre la soglia rientra comunque al ritmo Q_disp;
        #   quello che la tabella non chiede (ramo calante) va sulle sezioni di rientro con i pesi w_rientro.
        #   Senza, dopo il colmo la tabella smette di chiedere rientri e l'acqua oltre la soglia resta ferma;
        # - nessuno: nessuno scambio.
        if scambio == :sfioro
            for c in canali
                a = c.a
                @inbounds for i in 1:c.imax
                    c.Q_lat[i] = -(FREE_OVERFLOW(a.eta[i], c.argine_dx[i], Cd, g) + FREE_OVERFLOW(a.eta[i], c.argine_sx[i], Cd, g))*a.dx_int[i]
                end
            end
        elseif scambio == :tabella
            Q_esce   = 0.0  # portata uscente totale [m3/s]
            Q_rientro = 0.0  # rientro richiesto dalle tabelle [m3/s]
            for c in canali
                @inbounds for i in 1:c.imax
                    c.Q_lat[i] = c.senza_scambio[i] ? 0.0 : READ_EXCHANGE(data_depth, ys, first_row, last_row, c.sez[i], c.a.eta[i])
                    c.Q_lat[i] < 0.0 ? (Q_esce -= c.Q_lat[i]) : (Q_rientro += c.Q_lat[i])
                end
            end
            # Portata che il serbatoio può restituire in questo passo: volume oltre la soglia diviso per
            # T_piana, e comunque non più dell'acqua disponibile
            if tau_piana > 0.0
                # con il ritardo il volume disponibile è quello uscito fino a tau_piana prima della fine
                # del passo (storia del volume uscito, t_tot conta anche il riempimento)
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
            f_rientro = Q_rientro > 0.0 ? min(1.0, Q_disp/Q_rientro) : 0.0
            # rilascio lento della parte sotto la soglia: V_sotto/T_lento, sulle sezioni di rientro (w_rientro)
            Q_lento = T_lento > 0.0 ? min(V_sotto/T_lento, V_sotto/dt) : 0.0
            # serbatoio attivo: la parte di Q_disp che la tabella non chiede rientra sulle sezioni di rientro
            Q_extra = piana_attiva ? max(Q_disp - f_rientro*Q_rientro, 0.0) : 0.0
            for c in canali
                @inbounds for i in 1:c.imax
                    c.Q_lat[i] > 0.0 && (c.Q_lat[i] *= f_rientro)
                    T_lento > 0.0 && (c.Q_lat[i] += Q_lento*c.w_rientro[i])
                    piana_attiva  && (c.Q_lat[i] += Q_extra*c.w_rientro[i])
                end
            end
            # scritto così: con Q_lento = 0 e Q_extra = 0 i conti sono quelli senza rilascio lento e serbatoio attivo
            V_piana     += dt*(Q_esce - f_rientro*Q_rientro - Q_lento - Q_extra)
            V_rientrato += dt*f_rientro*Q_rientro + dt*Q_lento + dt*Q_extra
        end
        ####  FINE SCAMBIO LATERALE

        ####  CANALI: prima il ramo, con la diversione calcolata dalla portata del principale al passo precedente
        # (interfaccia a monte della sezione di diversione), poi il principale, che perde la diversione e riceve
        # l'uscita del ramo appena calcolata
        if con_ramo
            Q_div = INTERP_QQ(qq, P.a.q[sez_div])
            SOLVE_CHANNEL!(V, Q_div, dt, tol, g, data_depth, ys, first_row, last_row,
                           con_affluenti, scambio, con_ramo, nCS, time, IC)
            P.Q_ext .= 0.0
            P.Q_ext[sez_div]     = -Q_div
            P.Q_ext[sez_rientro] = V.a.q[V.imax+1]
        end
        SOLVE_CHANNEL!(P, Qin, dt, tol, g, data_depth, ys, first_row, last_row,
                       con_affluenti, scambio, con_ramo, nCS, time, IC; ponti = ponti, jaa = jaa)

        # --- Aggiornamento tempo e counter ---
        time += dt
        abs(time - t_out) < 1e-6 && (time = t_out)   # arrotondamento: istante di salvataggio raggiunto
        t_tot += dt
        nCS  += 1
        Q_aff_tot = sum(sum(c.Q_aff) for c in canali)  # Somma degli affluenti, per il bilancio
        Q_lat_tot = sum(sum(c.Q_lat) for c in canali)  # Scambio laterale netto (positivo se entra), per il bilancio
        for c in canali; c.Q_aff .= 0.0; end  # Reset portate affluenti
        # Bilancio di massa: volumi della simulazione (dopo il riempimento) e scambio con la piana di tutto il run
        B_lat_tutto += dt*Q_lat_tot
        if IC == 0
            B_monte += dt*P.a.q[1]; B_valle += dt*P.a.q[P.imax+1]; B_aff += dt*Q_aff_tot; B_lat += dt*Q_lat_tot
        end
        if nCS % 500 == 0
            println("Time step: ", nCS, " Time: ", @sprintf("%.4f", time), " dt: ", @sprintf("%.6f", dt),
                    con_ramo ? @sprintf("  diversione %.3f m3/s, uscita del ramo %.3f m3/s", Q_div, V.a.q[V.imax+1]) : "")
        end

        # --- Salvataggio risultati: solo agli istanti di salvataggio, ogni dt_output ---
        if time >= t_out
            for c in canali; WRITE_OUTPUT!(c, time, IC); end
            t_scritto = time
            t_out    += dt_output
        end

        for c in canali
            a = c.a
            # --- Aggiornamento geometrie finali ---
            @inbounds for i in 1:c.imax
                sec = READ_VALUES(data_depth, ys, first_row, last_row, c.sez[i], a.eta[i])
                a.A_b[i]     = sec.A
                a.β_b[i]     = sec.β
                a.den_γ_b[i] = sec.den
                a.b[i]       = sec.w
                a.rh_b[i]    = sec.rh
            end
        end

        if IC == 1
            # Non si controlla più |q − qn| < 0,01: sul Brenta completo non passa mai (oscillazioni locali e
            # differenza fissa nelle celle degli affluenti). Restano livello fermo e bilancio ingressi-uscita.

            # Livello fermo: ogni T_fermo si confronta il livello con quello di inizio finestra
            if time - t_fermo >= T_fermo
                fermo = true
                for c in canali
                    @inbounds for i in 1:c.imax
                        abs(c.a.eta[i] - c.eta_fermo[i]) >= tol_fermo && (fermo = false)
                    end
                    c.eta_fermo .= c.a.eta
                end
                t_fermo    = time
            end

            # Stazionario: durata minima passata, livello fermo nell'ultima finestra e ingressi uguali
            # all'uscita del principale (diversione e rientro del ramo si annullano)
            Q_in_tot = P.a.q[1] + Q_aff_tot + Q_lat_tot
            if time >= T_assestamento && fermo && abs(Q_in_tot - P.a.q[P.imax+1]) < 1e-3*Q_in_tot
                println("Condizioni iniziali raggiunte al tempo: ", nCS, ", time = ", time)
                B_iniziale   = sum(sum(c.a.A_b .* c.a.dx_int) for c in canali)  # volume in alveo all'inizio della simulazione
                # Ultimo stato del riempimento nei file IC_* (se non appena salvato) e stato iniziale della simulazione
                if t_scritto < time; for c in canali; WRITE_OUTPUT!(c, time, IC); end; end
                IC           = 0 # Disattiva condizioni iniziali
                nCS          = 1
                time         = 0.0
                for c in canali; WRITE_OUTPUT!(c, time, IC); end
                t_scritto    = time
                t_out        = time + dt_output
            end
        end
    end

    # Ultimo stato (fine degli idrogrammi o numero massimo di passi), se non appena salvato, e chiusura dei file
    if t_scritto < time; for c in canali; WRITE_OUTPUT!(c, time, IC); end; end
    for c in canali; CLOSE_OUTPUT!(c); end

    # --- CONTROLLO DEL BILANCIO DI MASSA ---
    if IC == 1
        println("Bilancio di massa non calcolato: il riempimento non si è concluso")
    else
        BILANCIO_DI_MASSA(joinpath(output_dir, "bilancio.txt"), scambio, B_iniziale, sum(sum(c.a.A_b .* c.a.dx_int) for c in canali),
                          B_monte, B_valle, B_aff, B_lat, V_piana, B_lat_tutto)
    end
    return Cint(0)   # codice di uscita dell'app: 0 = simulazione conclusa
end
