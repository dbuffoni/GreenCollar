# Glossary and rules of the translations

English is the original. `strings.csv` holds every word a player reads: one key, three languages. This page keeps the names the same everywhere: change a name here and in the catalogue together.

## Rules
- **Who speaks.** Head office: polite, dry, never surprised. The joke is that nothing is treated as a joke. Translate the joke, not the words; if it does not survive, write another one of the same size.
- **How players are addressed.** Italian: *tu*. French: *vous*. Neither language assumes who is playing: prefer forms without gender ("Ha finito", "La personne soussignée"). Characters and zombies have the gender of their model.
- **Never translated:** Green Collar, Overmore, Project Evergreen's "Evergreen", people's names, invitation codes, addresses, what is printed on a button of a controller (A, LB, View, Options).
- **Length.** Up to about a third longer than English. Names on buttons and in the backpack: shorter is better.
- **Placeholders** such as `{n}` keep their name and can move. Never build a sentence out of pieces in the code: write a whole one with placeholders.
- **Plurals.** `key.one` and `key.other`. In French, zero takes `.one`.
- **Non-violent mode.** A text that kills or crushes needs a second version under `key.mild`.
- **French typography.** No-break space (U+00A0) before `:` and `%` and inside « », narrow no-break space (U+202F) before `;`, `!` and `?`. Italian and English: none, and curly quotation marks.
- **Numbers, percentages, durations and dates** come from `L10n`, never written by hand with a unit.

`tests/test_locale.gd` checks all this, except whether it is funny. Neither translation has been read by a native editor yet.

## Names
| Key | English | Italiano | Français |
| --- | --- | --- | --- |
| **Offices** | | | |
| `office.hr` | Human resources | Risorse umane | Ressources humaines |
| `office.portal` | Employee portal | Portale del personale | Portail du personnel |
| `office.night` | Night shift | Turno di notte | Équipe de nuit |
| `office.reference` | Reference | Consultazione | Documentation |
| `office.supply` | Supply department | Ufficio acquisti | Service des achats |
| `office.review` | Performance review | Valutazione del rendimento | Évaluation des performances |
| `office.recruitment` | Recruitment office | Ufficio selezione | Service du recrutement |
| `office.equipment` | Issued equipment | Dotazione di servizio | Équipement fourni |
| `office.records` | Personnel records | Archivio del personale | Archives du personnel |
| `office.file` | Personnel file | Fascicolo personale | Dossier du personnel |
| `office.evacuation` | Evacuation | Evacuazione | Évacuation |
| `office.incident` | Incident report | Rapporto sull'incidente | Rapport d'incident |
| **Ranks** | | | |
| `rank.0` | HR Intern | Stagista RU | Stagiaire RH |
| `rank.1` | DR Assistant | Assistente RD | Auxiliaire RD |
| `rank.2` | DR Specialist | Specialista RD | Spécialiste RD |
| `rank.3` | Dead Business Partner | Partner per gli Affari Estinti | Partenaire des Affaires Éteintes |
| `rank.4` | Dead Line Manager | Responsabile Scadenze Mortali | Responsable des Échéances Fatales |
| `rank.5` | Dead Resources Director | Direzione Risorse Defunte | Direction des Ressources Défuntes |
| `rank.6` | Chief Dead Officer | Amministratore Deceduto | Président Défunt Général |
| **Phases** | | | |
| `stage.shift` | Regular shift | Turno ordinario | Service normal |
| `stage.exit1` | First exit | Prima uscita | Première sortie |
| `stage.over1` | Tier-one overtime | Straordinario di primo livello | Heures sup. de niveau 1 |
| `stage.exit2` | Second exit | Seconda uscita | Deuxième sortie |
| `stage.over2` | Tier-two overtime | Straordinario di secondo livello | Heures sup. de niveau 2 |
| `stage.open` | Open exit | Uscita aperta | Sortie ouverte |
| **Weapons** | | | |
| `weapon.revolver.name` | Revolver | Revolver | Revolver |
| `weapon.pistol.name` | Pistol | Pistola | Pistolet |
| `weapon.shotgun.name` | Pump Shotgun | Fucile a pompa | Fusil à pompe |
| `weapon.rifle.name` | Assault Rifle | Fucile d'assalto | Fusil d'assaut |
| `weapon.smg.name` | Submachine Gun | Mitraglietta | Pistolet-mitrailleur |
| `weapon.dbarrel.name` | Double-Barrel Shotgun | Doppietta | Fusil à canon double |
| `weapon.sniper.name` | Sniper Rifle | Fucile di precisione | Fusil de précision |
| `weapon.lmg.name` | Machine Gun | Mitragliatrice | Mitrailleuse |
| `weapon.crossbow.name` | Crossbow | Balestra | Arbalète |
| `weapon.nailgun.name` | Nail Gun | Sparachiodi | Cloueuse |
| `weapon.flamer.name` | Flamethrower | Lanciafiamme | Lance-flammes |
| `weapon.launcher.name` | Grenade Launcher | Lanciagranate | Lance-grenades |
| `weapon.tesla.name` | Shock Gun | Fucile elettrico | Fusil électrique |
| `weapon.extinguisher.name` | Fire Extinguisher | Estintore | Extincteur |
| `weapon.bat.name` | Spiked Bat | Mazza chiodata | Batte cloutée |
| `weapon.axe.name` | Fire Axe | Ascia antincendio | Hache d'incendie |
| **Traps** | | | |
| `trap.electric.name` | Electric Floor | Pavimento elettrico | Sol électrique |
| `trap.mine.name` | Stapler Mine | Mina spillatrice | Mine agrafeuse |
| `trap.water.name` | Water Puddle | Pozza d'acqua | Flaque d'eau |
| `trap.oil.name` | Printer Oil | Olio per stampanti | Huile d'imprimante |
| `trap.tacks.name` | Drawing Pins | Puntine da disegno | Punaises |
| `trap.tripwire.name` | Tripwire | Filo d'inciampo | Fil de détente |
| `trap.copybomb.name` | Exploding Copier | Fotocopiatrice esplosiva | Photocopieur explosif |
| `trap.vending.name` | Teetering Vending Machine | Distributore traballante | Distributeur bancal |
| `trap.fan.name` | Bladed Fan | Ventilatore a lame | Ventilateur à lames |
| `trap.sentry.name` | Sentry Turret | Torretta di guardia | Tourelle de garde |
| `trap.decoy.name` | Noise Decoy | Esca sonora | Leurre sonore |
| `trap.laser.name` | Laser | Laser | Laser |
| **Bombs and care** | | | |
| `bomb.phone.name` | Ringing Phone | Telefono che squilla | Téléphone qui sonne |
| `bomb.coffee.name` | Coffee Pot | Caffettiera | Cafetière |
| `bomb.soda.name` | Shaken Soda | Bibita agitata | Soda secoué |
| `bomb.toner.name` | Toner Bomb | Bomba al toner | Bombe de toner |
| `med.firstaid.name` | First Aid Kit | Kit medico | Trousse de secours |
| **Zombies** | | | |
| `zombie.clerk.name` | Clerk | Impiegato | Employé de bureau |
| `zombie.junior.name` | Junior Developer | Sviluppatore junior | Développeur junior |
| `zombie.janitor.name` | Janitor | Custode | Concierge |
| `zombie.manager.name` | Manager | Manager | Manager |
| `zombie.director.name` | Director | Direttrice | Directrice |
| `zombie.ceo.name` | CEO | Amministratore delegato | PDG |
| `zombie.guard.name` | Security Guard | Guardia giurata | Agent de sécurité |
| `zombie.developer.name` | Developer | Sviluppatrice | Développeuse |
| `zombie.accountant.name` | Accountant | Contabile | Comptable |
| `zombie.cleaner.name` | Cleaner | Addetta alle pulizie | Agente d'entretien |
| **Cards** | | | |
| `card.dmg.name` | Keen Eye | Occhio clinico | Œil de lynx |
| `card.mag.name` | Deep Pockets | Tasche profonde | Poches profondes |
| `card.intern.name` | Intern's Revenge | La rivincita dello stagista | La revanche du stagiaire |
| `card.crit.name` | Office Shot | Tiratore scelto | Tir de bureau |
| `card.pierce.name` | Tungsten Paperweight | Fermacarte al tungsteno | Presse-papiers en tungstène |
| `card.turret.name` | Armed Intern | Stagista armato | Stagiaire armé |
| `card.push.name` | Office Mover | Traslochi aziendali | Déménageur de bureaux |
| `card.tough.name` | Hardware Store | Ferramenta | Quincaillerie |
| `card.kb.name` | Motivational Push | Spinta motivazionale | Coup de pouce motivant |
| `card.trap.name` | Technical Manual | Manuale tecnico | Manuel technique |
| `card.crush.name` | Role Reversal | Capovolgimento dei ruoli | Renversement des rôles |
| `card.wall.name` | Instant Archive | Archivio istantaneo | Archives instantanées |
| `card.hp.name` | Health Insurance | Assicurazione sanitaria | Assurance maladie |
| `card.speed.name` | Comfortable Shoes | Scarpe comode | Chaussures confortables |
| `card.dash.name` | Cat Reflexes | Riflessi felini | Réflexes de chat |
| `card.leech.name` | Coffee Break | Pausa caffè | Pause café |
| `card.thorns.name` | Formal Complaint | Reclamo formale | Réclamation officielle |
| `card.heal.name` | Company First Aid Kit | Kit medico aziendale | Trousse de l'entreprise |
| `card.rate.name` | Itchy Finger | Dito nervoso | Doigt qui démange |
| `card.reload.name` | Touch Typing | Dattilografia | Dactylographie |
| `card.combo.name` | Multitasking | Multitasking | Multitâche |
| `card.rage.name` | Unpaid Overtime | Straordinari non pagati | Heures sup. non payées |
| `card.shock.name` | Urgent Meeting | Riunione urgente | Réunion urgente |
| `card.adren.name` | Triple Espresso | Triplo espresso | Triple expresso |
| **Categories** | | | |
| `cat.0.name` | Selection | Selezione | Sélection |
| `cat.1.name` | Training | Formazione | Formation |
| `cat.2.name` | Welfare | Benessere | Bien-être |
| `cat.3.name` | Productivity | Produttività | Productivité |
| **Gadgets** | | | |
| `gadget.laser.name` | Laser Pointer | Puntatore laser | Pointeur laser |
| `gadget.bands.name` | Rubber Bands | Elastici | Élastiques |
| `gadget.receipt.name` | Read Receipt | Conferma di lettura | Accusé de lecture |
| `gadget.reply.name` | Reply All | Rispondi a tutti | Répondre à tous |
| `gadget.postit.name` | Explosive Post-its | Post-it esplosivi | Post-it explosifs |
| `gadget.shredder.name` | Shredder | Distruggidocumenti | Broyeur |
| `gadget.feed.name` | Auto-Feed | Alimentatore automatico | Chargeur automatique |
| `gadget.storm.name` | Paper Storm | Tempesta di carta | Tempête de papier |
| `gadget.slam.name` | Slam the Door | Porta in faccia | Porte au nez |
| `gadget.confetti.name` | Confetti | Coriandoli | Confettis |
| `gadget.punch.name` | Hole Punch | Perforatrice | Perforatrice |
| `gadget.party.name` | Year-End Party | Festa di fine anno | Fête de fin d'année |
| `gadget.pencils.name` | Exploding Pencils | Matite esplosive | Crayons explosifs |
| `gadget.sender.name` | Return to Sender | Ritorno al mittente | Retour à l'expéditeur |
| `gadget.spike.name` | Paper Spike | Infilzacarte | Pique-notes |
| `gadget.tape.name` | Red Tape | Burocrazia | Paperasserie |
| `gadget.handy.name` | Handyman | Tuttofare | Bricoleur |
| `gadget.loose.name` | Loose Nails | Chiodi sparsi | Clous perdus |
| `gadget.magnet.name` | Magnet | Calamita | Aimant |
| `gadget.human.name` | Human Barricade | Barricata umana | Barricade humaine |
| `gadget.exit.name` | Early Exit | Uscita anticipata | Départ anticipé |
| `gadget.shells.name` | Toner Shells | Cartucce di toner | Cartouches de toner |
| `gadget.sever.name` | Severance | Liquidazione | Indemnité de départ |
| `gadget.golden.name` | Golden Handshake | Buonuscita d'oro | Parachute doré |
| `gadget.desk.name` | Desk Launcher | Lanciagranate da scrivania | Lance-grenades de bureau |
| `gadget.fill.name` | Auto-Fill | Compilazione automatica | Saisie automatique |
| `gadget.marker.name` | Highlighter | Evidenziatore | Surligneur |
| `gadget.results.name` | Quarterly Results | Risultati trimestrali | Résultats trimestriels |
| `gadget.domino.name` | Domino | Domino | Domino |
| `gadget.open.name` | Open-Plan Shot | Tiro open space | Tir en open space |
| `gadget.review.name` | Performance Review | Valutazione del rendimento | Évaluation annuelle |
| `gadget.printer.name` | Laser Printer | Stampante laser | Imprimante laser |
| `gadget.cord.name` | Extension Cord | Prolunga | Rallonge |
| `gadget.strip.name` | Power Strip | Ciabatta elettrica | Multiprise |
| `gadget.carpet.name` | Static Carpet | Moquette statica | Moquette statique |
| `gadget.blackout.name` | Blackout | Blackout | Panne générale |
| `gadget.mount.name` | Desk Mount | Supporto da scrivania | Support de bureau |
| `gadget.heat.name` | Overheat | Surriscaldamento | Surchauffe |
| `gadget.riot.name` | Riot Clipboard | Portablocco antisommossa | Porte-bloc antiémeute |
| `gadget.overtime.name` | Overtime Machine | Macchina da straordinari | Machine à heures sup. |
| `gadget.mix.name` | Toner Mix | Miscela di toner | Mélange de toner |
| `gadget.spilled.name` | Spilled Coffee | Caffè rovesciato | Café renversé |
| `gadget.air.name` | Compressed Air | Aria compressa | Air comprimé |
| `gadget.evergreen.name` | Project Evergreen | Progetto Evergreen | Projet Evergreen |
| `gadget.sticky.name` | Sticky Notes | Foglietti adesivi | Notes adhésives |
| `gadget.folders.name` | Subfolders | Sottocartelle | Sous-dossiers |
| `gadget.office.name` | Out of Office | Fuori sede | Absence du bureau |
| `gadget.hands.name` | All-Hands Meeting | Riunione plenaria | Réunion plénière |
