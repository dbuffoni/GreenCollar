# Catalogo di personaggi e animazioni

Generato da `src/catalog.gd` con `tools/catalogo.gd`: non modificarlo a mano.

Ogni animazione ha un codice univoco, per esempio **Z04.A32** = Junior developer, salto dell'ostacolo. I numeri da A01 a A29 sono comuni:
stesso numero, stesso movimento su tutti i personaggi. A31 (andatura), A32 (azione) e A33 (seconda azione) sono solo di quel personaggio.
Per rivederle da vicino: menu, *Modalità sviluppatore*, *Revisione personaggi*.

## Personaggi

| codice | nome | dal piano | descrizione |
|---|---|---|---|
| **Z01** | Amministratore | 5 e 10 | Uomo imponente, capelli grigi all'indietro, completo gessato nero strappato, cravatta bordeaux. È il capo dei piani 5 e 10: un quarto più alto degli altri, lento da abbattere, addita un giocatore e gli scaglia contro tutta l'orda. Sotto metà vita si infuria e accelera. |
| **Z02** | Direttrice | 8 | Donna in tailleur blu, camicia azzurra, caschetto scuro. Fragile ma pericolosa: alza le braccia, urla e fa correre chi le sta vicino. |
| **Z03** | Manager | 5 | Uomo molto grasso e calvo, camicia bianca macchiata, cravatta scura. Lento: vomita una pozza d'acido davanti a sé ed esplode quando muore. |
| **Z04** | Junior developer | 1 | Ragazzo magro, capelli ricci neri, felpa bordeaux, jeans e scarpe da ginnastica. Corre, è fragile, salta scrivanie e barricate basse. |
| **Z05** | Developer | 7 | Donna minuta, caschetto nero, cardigan grigio-verde, jeans strappati. Cerca le trappole, si china e le disattiva. |
| **Z06** | Contabile | 6 | Donna anziana, capelli grigi raccolti, cardigan prugna, pantaloni neri. Afferra un giocatore e lo trattiene finché qualcuno non le spara. |
| **Z07** | Impiegato | 1 | Uomo anziano, capelli grigi, maglione marrone sopra la camicia, pantaloni grigi. È lo zombie comune, presente a tutti i piani, in più tinte d'abito. Nessuna azione speciale. |
| **Z08** | Addetto pulizie | 3 | Uomo enorme e muscoloso, capelli corti, divisa verde oliva. Molto resistente: solleva sedie, vasi, pannelli e schedari e li lancia; sfonda i mobili in fretta. |
| **Z09** | Addetta pulizie | 2 | Donna robusta, capelli rossi raccolti, camice azzurro e pantaloni blu. Rovescia acqua: sul bagnato si scivola, ma la corrente ci passa. |
| **Z10** | Guardia | 4 | Uomo atletico, capelli corti scuri, divisa blu notte, pistola nella mano destra. Spara a caso, senza mirare, e colpisce anche gli altri zombie. Dopo otto colpi butta l'arma. |

Lo **strisciante** non è un personaggio a sé: dal piano 2, qualunque zombie in servizio può arrivare strisciando (A11).

## Animazioni comuni

Il codice completo si ottiene col personaggio davanti: Z01.A14, Z07.A14...

| numero | nome | descrizione | chi la usa in gioco |
|---|---|---|---|
| **A01** | Attesa | Fermo in piedi, curvo, dondola sul posto e respira. È la posa di quando non può avanzare. | tutti |
| **A02** | Camminata | Passo strascicato di base, busto curvo in avanti e braccia davanti al petto. | Z06, Z07 |
| **A03** | Corsa | Corsa piena, busto in avanti. | nessuno, è di riserva |
| **A04** | Colpo base | Allunga le braccia e colpisce chi ha davanti. Il danno arriva a metà del gesto. | tutti |
| **A05** | Stordito | Accusa il colpo: si piega, barcolla sul posto e scuote la testa. | tutti |
| **A06** | Morte: crollo lento | Barcolla, cede e si accascia a terra. | tutti |
| **A07** | Camminata zoppa | Zoppica vistosamente trascinando la gamba destra, braccia penzoloni. | Z06, Z07 |
| **A08** | Camminata a braccia tese | Avanza barcollando con le braccia protese in avanti, pronte ad afferrare. | Z06, Z07 |
| **A09** | Camminata sbandata | Avanza instabile, col busto che oscilla a destra e a sinistra. | Z06, Z07 |
| **A10** | Corsa curva | Corre molto piegato in avanti, con le mani che artigliano l'aria. | nessuno, è di riserva |
| **A11** | Strisciata | Si trascina a terra con le braccia. È lo zombie strisciante: può essere chiunque sia in servizio a quel piano. | tutti tranne Z01 |
| **A12** | Artigliata | Sferza con entrambe le braccia chi ha davanti. | tutti |
| **A13** | Morso | Si protende, afferra e morde al collo. | tutti |
| **A14** | Pugni alla porta | Martella con i pugni, furioso, la porta o il mobile alto che ha davanti. | tutti |
| **A15** | Graffi | Raspa freneticamente con tutte e due le mani, su una porta o su un mobile basso. | tutti |
| **A16** | Spallata alla porta | Si butta di peso contro la porta, più volte. | tutti |
| **A17** | Pugni al mobile alto | Vicinissimo a uno schedario o a uno scaffale, lo tempesta di pugni all'altezza del petto. | tutti |
| **A18** | Carica di spalla | Prende la rincorsa indietreggiando e sfonda di spalla; poi ripete. | tutti |
| **A19** | Spinta | Punta le mani a braccia tese e spinge con tutto il corpo inclinato. | tutti |
| **A20** | Pugni al mobile basso | Chino, colpisce ripetutamente il piano della scrivania con i due pugni. | tutti |
| **A21** | Allungo oltre l'ostacolo | Si sporge sopra il mobile basso e allunga le braccia per prendere chi sta dall'altra parte. | tutti |
| **A22** | Calcio | Prende a calci il mobile con la gamba destra. | tutti |
| **A23** | Inciampo | Inciampa, sbanda in avanti mulinando le braccia e ritrova l'equilibrio. | tutti |
| **A24** | Inciampo con caduta | Inciampa, cade in avanti su mani e ginocchia e si rialza. | tutti |
| **A25** | Folgorato | Rigido, trema tutto: è attraversato dalla corrente (pavimento elettrico, arma elettrica). | tutti |
| **A26** | Atterrato | Sbattuto a terra sulla schiena, poi si rialza (olio, filo teso). | tutti |
| **A27** | Morte: all'indietro | Colpito al petto, cade di schiena e resta a terra. | tutti |
| **A28** | Morte: gambe che cedono | Le gambe cedono e si affloscia sul posto. | tutti |
| **A29** | Morte: giravolta | Colpito alla spalla, gira su sé stesso e cade su un fianco. | tutti |

## Animazioni proprie

| codice | personaggio | nome | descrizione |
|---|---|---|---|
| **Z01.A31** | Amministratore | Passo da capo | Passi larghi, lenti e pesanti, con le spalle che rollano. |
| **Z01.A32** | Amministratore | Sei licenziato | Si ferma, alza il braccio destro e addita un giocatore. L'effetto arriva al 40%: per 7 secondi l'orda cerca solo lui. |
| **Z01.A33** | Amministratore | Furia | Si batte il petto e ruggisce verso il soffitto. Succede una volta, a metà vita: da lì è più veloce. |
| **Z02.A31** | Direttrice | Marcia rigida | Marcia a scatti, rigida, braccia tese lungo i fianchi. |
| **Z02.A32** | Direttrice | Richiamo | Alza entrambe le braccia sopra la testa e urla. Al 40% chi le sta entro 8 metri comincia a correre. |
| **Z03.A31** | Manager | Andatura dondolante | Dondola pesantemente da un lato all'altro, con le braccia staccate dal corpo. |
| **Z03.A32** | Manager | Vomito acido | Si inarca all'indietro, poi si piega in avanti e vomita. A metà gesto compare la pozza d'acido. |
| **Z04.A31** | Junior developer | Corsa scomposta | Corre veloce e disordinato, sbilanciato in avanti, braccia sciolte. |
| **Z04.A32** | Junior developer | Salto dell'ostacolo | Stacca, passa sopra la scrivania e atterra dall'altra parte. |
| **Z05.A31** | Developer | Passo ingobbito | Cammina ingobbita, collo proteso, avambracci alzati e dita che si muovono come su una tastiera. |
| **Z05.A32** | Developer | Sabotaggio | Si accovaccia e strappa freneticamente i cavi della trappola con entrambe le mani. Alla fine la trappola è fuori uso. |
| **Z06.A32** | Contabile | Presa | Getta le braccia in avanti e stringe chi ha davanti. Afferra al 60% del gesto. |
| **Z06.A33** | Contabile | Stretta | Tiene la vittima fra le braccia, davanti al petto, e la scuote. Dura fino a 4 secondi, o finché non le si spara. |
| **Z08.A31** | Addetto pulizie | Passo da gorilla | Avanza pesante, spalle curve e braccia piegate, come un gorilla. |
| **Z08.A32** | Addetto pulizie | Lancio del mobile | Raccoglie un mobile da terra, lo alza sopra la testa e lo scaglia con due mani. Parte al 62%. |
| **Z09.A31** | Addetta pulizie | Passo strascicato | Trascina i piedi, con la mano destra bassa come se portasse un secchio. |
| **Z09.A32** | Addetta pulizie | Secchiata | Lancia l'acqua in avanti con un ampio gesto delle due braccia. A metà gesto compare la pozza. |
| **Z10.A31** | Guardia | Passo stordito | Barcolla, braccio destro rigido lungo il fianco con la pistola in mano, testa ciondolante. |
| **Z10.A32** | Guardia | Spari a caso | Ondeggia e spara fino a tre colpi in direzioni casuali, col braccio che scatta a ogni colpo. |
| **Z10.A33** | Guardia | Arma scarica | Scuote la pistola vuota, la guarda, poi abbassa il braccio con rabbia e la butta. |

## Elenco completo dei codici

**Z01 Amministratore**: Z01.A01 Attesa, Z01.A02 Camminata, Z01.A03 Corsa, Z01.A04 Colpo base, Z01.A05 Stordito, Z01.A06 Morte: crollo lento, Z01.A07 Camminata zoppa, Z01.A08 Camminata a braccia tese, Z01.A09 Camminata sbandata, Z01.A10 Corsa curva, Z01.A11 Strisciata, Z01.A12 Artigliata, Z01.A13 Morso, Z01.A14 Pugni alla porta, Z01.A15 Graffi, Z01.A16 Spallata alla porta, Z01.A17 Pugni al mobile alto, Z01.A18 Carica di spalla, Z01.A19 Spinta, Z01.A20 Pugni al mobile basso, Z01.A21 Allungo oltre l'ostacolo, Z01.A22 Calcio, Z01.A23 Inciampo, Z01.A24 Inciampo con caduta, Z01.A25 Folgorato, Z01.A26 Atterrato, Z01.A27 Morte: all'indietro, Z01.A28 Morte: gambe che cedono, Z01.A29 Morte: giravolta, Z01.A31 Passo da capo, Z01.A32 Sei licenziato, Z01.A33 Furia

**Z02 Direttrice**: Z02.A01 Attesa, Z02.A02 Camminata, Z02.A03 Corsa, Z02.A04 Colpo base, Z02.A05 Stordito, Z02.A06 Morte: crollo lento, Z02.A07 Camminata zoppa, Z02.A08 Camminata a braccia tese, Z02.A09 Camminata sbandata, Z02.A10 Corsa curva, Z02.A11 Strisciata, Z02.A12 Artigliata, Z02.A13 Morso, Z02.A14 Pugni alla porta, Z02.A15 Graffi, Z02.A16 Spallata alla porta, Z02.A17 Pugni al mobile alto, Z02.A18 Carica di spalla, Z02.A19 Spinta, Z02.A20 Pugni al mobile basso, Z02.A21 Allungo oltre l'ostacolo, Z02.A22 Calcio, Z02.A23 Inciampo, Z02.A24 Inciampo con caduta, Z02.A25 Folgorato, Z02.A26 Atterrato, Z02.A27 Morte: all'indietro, Z02.A28 Morte: gambe che cedono, Z02.A29 Morte: giravolta, Z02.A31 Marcia rigida, Z02.A32 Richiamo

**Z03 Manager**: Z03.A01 Attesa, Z03.A02 Camminata, Z03.A03 Corsa, Z03.A04 Colpo base, Z03.A05 Stordito, Z03.A06 Morte: crollo lento, Z03.A07 Camminata zoppa, Z03.A08 Camminata a braccia tese, Z03.A09 Camminata sbandata, Z03.A10 Corsa curva, Z03.A11 Strisciata, Z03.A12 Artigliata, Z03.A13 Morso, Z03.A14 Pugni alla porta, Z03.A15 Graffi, Z03.A16 Spallata alla porta, Z03.A17 Pugni al mobile alto, Z03.A18 Carica di spalla, Z03.A19 Spinta, Z03.A20 Pugni al mobile basso, Z03.A21 Allungo oltre l'ostacolo, Z03.A22 Calcio, Z03.A23 Inciampo, Z03.A24 Inciampo con caduta, Z03.A25 Folgorato, Z03.A26 Atterrato, Z03.A27 Morte: all'indietro, Z03.A28 Morte: gambe che cedono, Z03.A29 Morte: giravolta, Z03.A31 Andatura dondolante, Z03.A32 Vomito acido

**Z04 Junior developer**: Z04.A01 Attesa, Z04.A02 Camminata, Z04.A03 Corsa, Z04.A04 Colpo base, Z04.A05 Stordito, Z04.A06 Morte: crollo lento, Z04.A07 Camminata zoppa, Z04.A08 Camminata a braccia tese, Z04.A09 Camminata sbandata, Z04.A10 Corsa curva, Z04.A11 Strisciata, Z04.A12 Artigliata, Z04.A13 Morso, Z04.A14 Pugni alla porta, Z04.A15 Graffi, Z04.A16 Spallata alla porta, Z04.A17 Pugni al mobile alto, Z04.A18 Carica di spalla, Z04.A19 Spinta, Z04.A20 Pugni al mobile basso, Z04.A21 Allungo oltre l'ostacolo, Z04.A22 Calcio, Z04.A23 Inciampo, Z04.A24 Inciampo con caduta, Z04.A25 Folgorato, Z04.A26 Atterrato, Z04.A27 Morte: all'indietro, Z04.A28 Morte: gambe che cedono, Z04.A29 Morte: giravolta, Z04.A31 Corsa scomposta, Z04.A32 Salto dell'ostacolo

**Z05 Developer**: Z05.A01 Attesa, Z05.A02 Camminata, Z05.A03 Corsa, Z05.A04 Colpo base, Z05.A05 Stordito, Z05.A06 Morte: crollo lento, Z05.A07 Camminata zoppa, Z05.A08 Camminata a braccia tese, Z05.A09 Camminata sbandata, Z05.A10 Corsa curva, Z05.A11 Strisciata, Z05.A12 Artigliata, Z05.A13 Morso, Z05.A14 Pugni alla porta, Z05.A15 Graffi, Z05.A16 Spallata alla porta, Z05.A17 Pugni al mobile alto, Z05.A18 Carica di spalla, Z05.A19 Spinta, Z05.A20 Pugni al mobile basso, Z05.A21 Allungo oltre l'ostacolo, Z05.A22 Calcio, Z05.A23 Inciampo, Z05.A24 Inciampo con caduta, Z05.A25 Folgorato, Z05.A26 Atterrato, Z05.A27 Morte: all'indietro, Z05.A28 Morte: gambe che cedono, Z05.A29 Morte: giravolta, Z05.A31 Passo ingobbito, Z05.A32 Sabotaggio

**Z06 Contabile**: Z06.A01 Attesa, Z06.A02 Camminata, Z06.A03 Corsa, Z06.A04 Colpo base, Z06.A05 Stordito, Z06.A06 Morte: crollo lento, Z06.A07 Camminata zoppa, Z06.A08 Camminata a braccia tese, Z06.A09 Camminata sbandata, Z06.A10 Corsa curva, Z06.A11 Strisciata, Z06.A12 Artigliata, Z06.A13 Morso, Z06.A14 Pugni alla porta, Z06.A15 Graffi, Z06.A16 Spallata alla porta, Z06.A17 Pugni al mobile alto, Z06.A18 Carica di spalla, Z06.A19 Spinta, Z06.A20 Pugni al mobile basso, Z06.A21 Allungo oltre l'ostacolo, Z06.A22 Calcio, Z06.A23 Inciampo, Z06.A24 Inciampo con caduta, Z06.A25 Folgorato, Z06.A26 Atterrato, Z06.A27 Morte: all'indietro, Z06.A28 Morte: gambe che cedono, Z06.A29 Morte: giravolta, Z06.A32 Presa, Z06.A33 Stretta

**Z07 Impiegato**: Z07.A01 Attesa, Z07.A02 Camminata, Z07.A03 Corsa, Z07.A04 Colpo base, Z07.A05 Stordito, Z07.A06 Morte: crollo lento, Z07.A07 Camminata zoppa, Z07.A08 Camminata a braccia tese, Z07.A09 Camminata sbandata, Z07.A10 Corsa curva, Z07.A11 Strisciata, Z07.A12 Artigliata, Z07.A13 Morso, Z07.A14 Pugni alla porta, Z07.A15 Graffi, Z07.A16 Spallata alla porta, Z07.A17 Pugni al mobile alto, Z07.A18 Carica di spalla, Z07.A19 Spinta, Z07.A20 Pugni al mobile basso, Z07.A21 Allungo oltre l'ostacolo, Z07.A22 Calcio, Z07.A23 Inciampo, Z07.A24 Inciampo con caduta, Z07.A25 Folgorato, Z07.A26 Atterrato, Z07.A27 Morte: all'indietro, Z07.A28 Morte: gambe che cedono, Z07.A29 Morte: giravolta

**Z08 Addetto pulizie**: Z08.A01 Attesa, Z08.A02 Camminata, Z08.A03 Corsa, Z08.A04 Colpo base, Z08.A05 Stordito, Z08.A06 Morte: crollo lento, Z08.A07 Camminata zoppa, Z08.A08 Camminata a braccia tese, Z08.A09 Camminata sbandata, Z08.A10 Corsa curva, Z08.A11 Strisciata, Z08.A12 Artigliata, Z08.A13 Morso, Z08.A14 Pugni alla porta, Z08.A15 Graffi, Z08.A16 Spallata alla porta, Z08.A17 Pugni al mobile alto, Z08.A18 Carica di spalla, Z08.A19 Spinta, Z08.A20 Pugni al mobile basso, Z08.A21 Allungo oltre l'ostacolo, Z08.A22 Calcio, Z08.A23 Inciampo, Z08.A24 Inciampo con caduta, Z08.A25 Folgorato, Z08.A26 Atterrato, Z08.A27 Morte: all'indietro, Z08.A28 Morte: gambe che cedono, Z08.A29 Morte: giravolta, Z08.A31 Passo da gorilla, Z08.A32 Lancio del mobile

**Z09 Addetta pulizie**: Z09.A01 Attesa, Z09.A02 Camminata, Z09.A03 Corsa, Z09.A04 Colpo base, Z09.A05 Stordito, Z09.A06 Morte: crollo lento, Z09.A07 Camminata zoppa, Z09.A08 Camminata a braccia tese, Z09.A09 Camminata sbandata, Z09.A10 Corsa curva, Z09.A11 Strisciata, Z09.A12 Artigliata, Z09.A13 Morso, Z09.A14 Pugni alla porta, Z09.A15 Graffi, Z09.A16 Spallata alla porta, Z09.A17 Pugni al mobile alto, Z09.A18 Carica di spalla, Z09.A19 Spinta, Z09.A20 Pugni al mobile basso, Z09.A21 Allungo oltre l'ostacolo, Z09.A22 Calcio, Z09.A23 Inciampo, Z09.A24 Inciampo con caduta, Z09.A25 Folgorato, Z09.A26 Atterrato, Z09.A27 Morte: all'indietro, Z09.A28 Morte: gambe che cedono, Z09.A29 Morte: giravolta, Z09.A31 Passo strascicato, Z09.A32 Secchiata

**Z10 Guardia**: Z10.A01 Attesa, Z10.A02 Camminata, Z10.A03 Corsa, Z10.A04 Colpo base, Z10.A05 Stordito, Z10.A06 Morte: crollo lento, Z10.A07 Camminata zoppa, Z10.A08 Camminata a braccia tese, Z10.A09 Camminata sbandata, Z10.A10 Corsa curva, Z10.A11 Strisciata, Z10.A12 Artigliata, Z10.A13 Morso, Z10.A14 Pugni alla porta, Z10.A15 Graffi, Z10.A16 Spallata alla porta, Z10.A17 Pugni al mobile alto, Z10.A18 Carica di spalla, Z10.A19 Spinta, Z10.A20 Pugni al mobile basso, Z10.A21 Allungo oltre l'ostacolo, Z10.A22 Calcio, Z10.A23 Inciampo, Z10.A24 Inciampo con caduta, Z10.A25 Folgorato, Z10.A26 Atterrato, Z10.A27 Morte: all'indietro, Z10.A28 Morte: gambe che cedono, Z10.A29 Morte: giravolta, Z10.A31 Passo stordito, Z10.A32 Spari a caso, Z10.A33 Arma scarica
