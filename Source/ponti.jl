# Ponti come condizioni al contorno interne: sull'interfaccia tra la sezione di monte m e la sezione m+1 la
# quantità di moto non si risolve, e la portata è quella della scala di deflusso del ponte al livello della sezione
# di monte, Q = Q_hq(η_m), trattata in modo implicito nel Newton. La stessa portata esce dalla cella m ed entra nella
# cella m+1, quindi la massa si conserva.
#
# File dei ponti (riga 18 di settings.txt, vuota o "nessuno" = nessun ponte): CSV con l'intestazione nome,sezione_monte,scala_di_deflusso e una riga
# per ponte; sezione_monte è un nome di topologia_sezioni.csv (canale principale), la scala ha due colonne,
# quota [m s.l.m.] e portata [m³/s], senza intestazione.

# Legge una scala di deflusso e la rende utilizzabile: punti ordinati per portata, tolti quelli con quota non
# crescente (il Newton vuole Q crescente con il livello), aggiunto il punto a portata nulla alla quota del talweg
function READ_HQ(file, z_fondo)
    P = Tuple{Float64,Float64}[]
    for l in readlines(file)
        s = strip(replace(l, '﻿' => ""))
        isempty(s) && continue
        v = split(s, r"[,;\s]+"; keepempty = false)
        push!(P, (parse(Float64, v[1]), parse(Float64, v[2])))
    end
    sort!(P, by = p -> p[2])
    z = Float64[]; Q = Float64[]; tolti = Tuple{Float64,Float64}[]
    if z_fondo < P[1][1] && P[1][2] > 0
        push!(z, z_fondo); push!(Q, 0.0)
    end
    for (zi, Qi) in P
        if isempty(z) || (zi > z[end] && Qi > Q[end])
            push!(z, zi); push!(Q, Qi)
        else
            push!(tolti, (zi, Qi))
        end
    end
    return (z = z, Q = Q, tolti = tolti)
end

# Portata della scala al livello eta e sua derivata dQ/dη: lineare a tratti; sotto il primo punto portata del primo
# punto (0 se c'è il punto sul talweg) con derivata del primo tratto, oltre l'ultimo punto estrapolata con l'ultimo tratto
@inline function Q_HQ(hq, eta)
    z = hq.z; Q = hq.Q; n = length(z)
    if eta <= z[1]
        return (Q[1], (Q[2] - Q[1])/(z[2] - z[1]))
    end
    j = eta >= z[n] ? n - 1 : searchsortedlast(z, eta)
    s = (Q[j+1] - Q[j])/(z[j+1] - z[j])
    return (Q[j] + s*(eta - z[j]), s)
end

# Legge il file dei ponti: per ogni ponte nome, cella di monte (numero della sezione nel canale principale) e scala
function READ_BRIDGES(file, local_slope, talweg, n_principale)
    (file == "" || lowercase(file) == "nessuno") && return NamedTuple[]
    isfile(file) || error("Riga 18 di settings.txt: file dei ponti '$file' non trovato")
    f_top = joinpath(dirname(local_slope), "topologia_sezioni.csv")
    nomi = [String(strip(split(l, ',')[2])) for l in readlines(f_top)[2:end] if !isempty(strip(l))]
    ponti = NamedTuple[]
    for l in readlines(file)[2:end]
        isempty(strip(l)) && continue
        c = String.(strip.(split(l, ',')))
        length(c) == 3 || error("'$file': servono 3 colonne (nome,sezione_monte,scala_di_deflusso), trovate $(length(c)) in: $l")
        nome, s, f = c
        isfile(f) || error("'$file': scala di deflusso del ponte $nome '$f' non trovata")
        m = findfirst(==(s), nomi)
        (m === nothing || !(1 <= m < n_principale)) && error("Ponte $nome: sezione di monte '$s' non trovata nel canale principale")
        hq = READ_HQ(f, talweg[m])
        println("Ponte $nome: interfaccia tra $(nomi[m]) e $(nomi[m+1]) (celle $m e $(m+1)), scala $f, ",
                "$(length(hq.z)) punti da $(round(hq.z[1], digits = 2)) a $(round(hq.z[end], digits = 2)) m",
                isempty(hq.tolti) ? "" : ", tolti $(length(hq.tolti)) punti con quota non crescente: $(hq.tolti)")
        push!(ponti, (nome = nome, m = m, hq = hq))
    end
    return ponti
end
