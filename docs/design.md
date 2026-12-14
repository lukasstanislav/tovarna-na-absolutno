# Továrna na absolutno - design dokument RTS

Dec 14, 2026 · @Luke

## Přehled

Singleplayerová RTS podle románu Karla Čapka *Továrna na absolutno* (1922). Hráč řídí MEAS, koncern G.H. Bondyho. Karburátory dávají téměř zadarmo energii, ale uvolňují i Absolutno, které z lidí dělá věřící. Hrozbou je samotná ekonomika.

**Pilíře**

- **Moc má svou cenu.** Každé zvýšení výroby zvyšuje riziko, že přijdete o lidi.
- **Nepřítel roste zevnitř.** Sekty vznikají ve vašich vlastních čtvrtích, nejen na okraji mapy.
- **Viditelný tlak.** Hráč vždy vidí, jak Víra roste, a může zasáhnout dřív, než to praskne.
- **Satira, ne temnota.** Čapkův tón: absurdní, ironický, lidský.

**Omezení rozsahu (sólo vývojář)**

- Pouze singleplayer, žádný multiplayer. Nejdřív volná hra (skirmish), kampaně později.
- Jedna hratelná frakce (MEAS). Soupeřící mocnosti a sekty ovládá AI.
- Tři utratitelné suroviny a jeden ukazatel.
- Malé mapy, desítky jednotek, ne stovky.
- Práva: Čapek zemřel v roce 1938, takže český originál je v EU volné dílo. Vyšel v roce 1922, takže by měl být volným dílem i v USA. Pozdější anglické překlady mohou být stále chráněné. Pracujte s českým textem.

## Základní smyčka a pole Absolutna

Hmota jde do Karburátoru a vychází jako energie plus Absolutno. Energie pohání výrobu a peníze. Absolutno zvyšuje Víru všech v okolí, dokud se neobrátí.

```mermaid
flowchart LR
    title["Každá cesta k vyšší výrobě zvyšuje i Víru"]
    style title fill:none,stroke:none

    uhli[Uhlí] --> karb[Karburátor]
    karb --> energie[Energie]
    energie --> tovarny[Továrny]
    tovarny -- "ceny klesají s růstem výroby" --> penize[Peníze]

    karb -- vyzařuje --> pole[Pole Absolutna]
    tovarny -- "při škrcení" --> necinni[Nečinní dělníci]

    pole --> vira[Víra roste]
    necinni --> vira

    vira -- "při 100" --> obraceni[Obrácení]
    obraceni --> sekty[Vznikají sekty]

    style vira fill:#e3eefc,stroke:#2f6fd6,stroke-width:2px
```

Běžící reaktory i škrcení továren živí Víru. Bezpečná cesta k růstu neexistuje.

**Pole Absolutna**

- Každý běžící Karburátor vyzařuje pole. Jeho síla klesá se vzdáleností.
- Síla pole roste s velikostí reaktoru a s tím, jak naplno běží.
- Pole více reaktorů se sčítají.
- Každý člověk a každá budova v poli časem získává Víru.
- Víra se zobrazuje jako ukazatel u každé jednotky a jako teplotní mapa.

V knize nepomohlo ani zalití reaktorů betonem. Čisté technické řešení neexistuje. Pomáhá jen vzdálenost, čas a méně reaktorů.

## Suroviny a ekonomika

Tři suroviny se utrácejí, energie je tok a Absolutno je ukazatel, který hráč řídí, ale nikdy neutrácí.

| Surovina | Zdroj | Použití |
| --- | --- | --- |
| Uhlí (jakákoli hmota) | Doly, vrakoviště | Palivo pro Karburátor. Málo dá hodně energie. |
| Ocel | Důl + slévárna (potřebuje energii) | Budovy, zbraně, vozidla. Hlavní úzké hrdlo. |
| Peníze | Prodej zboží na trhu | Nábor, výzkum, úplatky |
| Energie | Karburátory | Pohání továrny. Za sekundu, neukládá se. |
| Absolutno (ukazatel) | Každý běžící Karburátor | Pole na mapě. Zvyšuje Víru. |

**Nadvýroba**

- Továrny v poli vyrábějí samy od sebe a časem čím dál rychleji. V knize se svět topí ve zboží.
- Každý druh výrobku má jednu cenovou křivku. Víc nabídky znamená nižší cenu.
- Vyšší výroba může vynést *méně* peněz.
- Řešení: přiškrtit továrny, otevřít nové trhy dobytím, ničit přebytky.

**Škrcení výroby živí obracení**

- Přiškrcená továrna nechá své dělníky nečinné.
- Nečinní dělníci získávají Víru rychleji než zaměstnaní.
- Řešení nadvýroby tedy zhoršuje problém s obracením.
- Protitah: přesunout nečinné dělníky mimo pole, dát jim jinou práci (stavba, těžba daleko od reaktorů), nebo krátce riskovat.

To je hlavní dilema: plný chod sráží ceny, pomalý chod obrací lidi.

## Obyvatelstvo a obracení

Každý člověk má hodnotu Víry od 0 do 100. Lidé se liší v tom, jak rychle jim roste a jak ovlivňují ostatní. Všechna čísla níže jsou zástupná, k doladění.

**Stupně Víry**

1. **Klidný (0-49)** - normální chování.
2. **Zasažený (50-99)** - na mapě září. Pracuje nevyzpytatelně. Ještě se dá zachránit.
3. **Obrácený (100)** - přestane pracovat pro MEAS. Přidá se k sektě, nebo založí novou.

**Co zvyšuje Víru**

- Síla pole v místě jednotky. Čím blíž ke Karburátoru, tím rychleji.
- Nečinnost. Nečinní dělníci získávají Víru rychleji než zaměstnaní.
- Vůdci s Vírou nad 50 v okolí. Jejich vliv sílí, jak jim Víra roste.

**Co snižuje Víru**

- Čas strávený mimo jakékoli pole.
- Četníci v okolí (silný účinek).
- Nevěřící v okolí (slabý účinek).
- Vůdci s Vírou pod 50 v okolí. Jejich vliv sílí, jak jim Víra klesá.
- Nevěřící předák snižuje Víru celé své skupině.

**Vlastnosti**

| Vlastnost | Podíl obyvatel | Účinek | Kompromis |
| --- | --- | --- | --- |
| Běžný | Většina | Základní růst Víry | Žádný |
| Vůdce | Bude rozhodnuto | Kombinuje se s jakoukoli jinou vlastností. Táhne Víru lidí v okolí k té své: nad 50 ji zvyšuje, pod 50 snižuje. Vliv sílí, čím dál je jeho Víra od 50. Nikoho neobrátí najednou. | Zvyšuje produktivitu v okolí. Věřící vůdce je hrozba, nevěřící vůdce přínos. |
| Nevěřící | Náhodně 10-20 % | Získává Víru mnohem pomaleji. Mírně snižuje Víru lidí v okolí. | Jako dělník: žádná vyšší mzda, ale natrvalo opustí mapu, pokud jsou spolupracovníci příliš zbožní. |

**Odhalování vlastností**

- Při náboru jsou vlastnosti skryté. Každá se po čase odhalí s určitou pravděpodobností.
- Noví zaměstnanci mohou přijít s určitou počáteční Vírou. Později ve hře s vyšší.

**Role**

Existuje jedna úroveň řízení: dělníci a předáci.

| Role | Kdo ji může zastávat | Mzda | Účinek |
| --- | --- | --- | --- |
| Dělník | Kdokoli | Základní | Pracuje |
| Předák | Kterýkoli dělník. 10 % počáteční pracovní síly začíná jako předáci, náhodně věřící i nevěřící. | 1,5x dělník plus příplatek za každého dělníka ve skupině. Stejný model pro věřící i nevěřící. | Vede skupinu. Nevěřící předák v ní Víru snižuje, věřící zvyšuje. Obrácení lidé v okolí nevěřícího předáka napadají; má jen šanci přežít. |
| Četník | Pouze nevěřící | Vyšší než dělník | Nepracuje. Snižuje Víru mnohem silněji než nevěřící. |

Aby přežil, hráč povyšuje nevěřící a sesazuje věřící. Nevěřících je málo, takže jejich skupiny jsou velké a drahé. To je jejich cena.

**Poznámky k designu**

- Skryté vlastnosti mohou způsobit, že obracení působí náhodně. Ukazatele Víry jsou proto vidět od začátku a odhalená vlastnost dostane ikonu u jednotky.
- Vůdci vytvářejí postupné řetězové reakce, ne okamžité obrácení. Protitah: sesadit věřícího vůdce, nebo ho nechat četníky zatknout či izolovat.
- Nevěřící jsou přirozená posádka pro práci u reaktorů a jediný zdroj četníků a silných předáků. Je jich málo, takže kam je nasadit, je klíčové rozhodnutí.

## Budovy a umístění továren

Větší továrny potřebují víc energie a energie se se vzdáleností ztrácí. Největší továrny proto musí stát nejblíž Karburátorům, nejhlouběji v poli Absolutna.

**Velikost továrny a vzdálenost**

| Typ továrny | Potřeba energie | Max. vzdálenost od Karburátoru | Dělníci | Výkon |
| --- | --- | --- | --- | --- |
| Dílna | Nízká | Daleko | Málo | Nízký |
| Továrna | Střední | Středně | Středně | Střední |
| Závod | Vysoká | Blízko | Hodně | Vysoký |

Důsledek: nejproduktivnější budovy dávají nejvíc dělníků do nejsilnějšího pole. Růst a riziko obracení rostou spolu.

**Jak pravidlo obejít**

- **Elektrické vedení** stojí ocel a prodlužuje dosah, se ztrátou energie na každém úseku.
- **Malé Karburátory** mají slabší pole, ale i menší výkon. Hodí se pro dílny na okraji.
- **Umístění bydlení**: dělníci odpočívají doma. Bydlení mimo pole nechá Víru přes noc klesnout. Bydlení v poli situaci zhoršuje.

**Seznam budov (první verze)**

- Karburátor (malý, velký)
- Důl, vrakoviště
- Slévárna (uhlí + energie na ocel)
- Dílna, továrna, závod
- Bydlení
- Obchodní dům (prodává zboží, ukazuje ceny)
- Četnická stanice
- Kasárna, vozový park, letiště
- Inženýrská kancelář (výzkum, nástroje k odstavení reaktorů)

Sekty mohou budovy obsadit a udělat z nich chrámy. Chrám šíří Víru i bez reaktoru v okolí.

## Jednotky

MEAS a soupeřící mocnosti sdílejí technologii 20. let. Sekty mají vlastní sadu postavenou na obracení, ne na palebné síle. Každá lidská jednotka má ukazatel Víry a může mít vlastnost.

**MEAS a soupeřící mocnosti**

| Jednotka | Role | Poznámky |
| --- | --- | --- |
| Dělník | Těží, staví, obsluhuje továrny | Nejvíc vystavený obracení |
| Inženýr | Staví, opravuje a bezpečně odstavuje Karburátory | Drahý, je jich málo |
| Četník | Snižuje Víru v okolí, zatýká zasažené vůdce | Pouze z nevěřících. Stojí víc než dělník a nepracuje. Slabý v boji |
| Pěchota | Základní bojovník | Levná |
| Kulometné družstvo | Drží pozice | Pomalé |
| Dělostřelectvo | Obléhání, ničí chrámy a reaktory | Potřebuje obsluhu |
| Obrněný vůz | Rychlé nájezdy | Potřebuje energii |
| Letadlo | Pozdní fáze hry, dlouhý dosah | Jeho malý Karburátor šíří pole všude, kudy letí |

**Sekty (AI, vznikají během hry)**

| Jednotka | Role | Poznámky |
| --- | --- | --- |
| Fanatik | Levný bojovník na blízko | Nikdy neustupuje |
| Prorok | Obrací nepřátelské jednotky v okolí | Hlavní hrozba, prioritní cíl |
| Divotvůrce | Léčí, vyvolává náhodné zázraky | Události na mapě |
| Poutníci | Neozbrojený dav | Blokují cesty, zpomalují logistiku |

Obrácené jednotky zůstávají pod kontrolou AI. Spojenectví se sektou nebo její ovládání v první verzi nebude. Může přijít v pozdější verzi.

## Průběh hry a podmínky vítězství

Zápas má čtyři fáze. Hráč může vyhrát silou, nebo zdrženlivostí.

1. **Začátek** - uhlí a ocel, žádné reaktory. Pomalé a bezpečné.
2. **Rozmach** - první Karburátor. Výroba vyskočí. Víra začne růst.
3. **Krize** - nadvýroba sráží ceny, odštěpují se první sekty. Nepřátelé zevnitř i zvenku.
4. **Největší válka** - bojují všechny mocnosti i sekty, jako na konci knihy.

**Podmínky vítězství**

- **Nadvláda** - porazit soupeřící mocnosti dřív, než vaše čtvrti padnou sektám.
- **Zdrženlivost** - přežít Největší válku a odstavit všechny Karburátory na mapě. Nejblíž konci knihy.

**Podmínky prohry**

- Ústředí MEAS je obráceno nebo zničeno.
- Rozpad pracovní síly. Když dojdou peníze, nezaplacení dělníci odcházejí, nevěřící jako první. Jakmile nikdo nezbude (odešli nebo se obrátili), firma padne. Děje se to postupně, ne najednou.

## Ovládání, čas a nábor

Hráč ovládá jednotlivce i týmy přímo, jako v klasické RTS. Hra má cyklus dne a noci a umožňuje i klidný, obranný styl hraní.

**Ovládání**

- Každého člověka lze vybrat a poslat kamkoli. Dojde na místo.
- Pokud se tam nic neděje a má přidělenou práci, vrátí se k ní a pokračuje.
- Tým (předák a jeho dělníci) jedná jako jeden celek. Výběr člena vybere celý tým.
- Dělníkovi lze nařídit, aby tým opustil a stal se samostatným. Příkaz musí být rychle dostupný (klávesová zkratka), protože je potřeba hlavně v krizi.
- Týmům se přidělují úkoly, například práce v továrně. Vojáci tvoří čety bez předáka, četníci jednají samostatně.

**Čas**

- Simulace běží na 10 ticích za sekundu.
- Cyklus dne a noci trvá 10 minut, noc z toho zhruba 2 minuty. Hodnoty se doladí.
- Cílová délka zápasu je 45-60 minut. Doladí se.
- Hra má jít hrát i v klidu: obranný styl s pomalou výstavbou a málo reaktory má být platná cesta, ne jistá prohra.

**Nábor**

- Noví lidé přicházejí ze světa. Žádný limit počtu.
- Každý potřebuje ubytování. Bez volného lůžka nelze nabírat.
- Lidé najatí později ve hře mohou přijít už částečně obrácení.

**Počáteční hodnoty (zástupné, mírné, k doladění)**

| Parametr | Hodnota |
| --- | --- |
| Růst Víry ve středu pole velkého Karburátoru | +0,2 za sekundu (0 na 100 zhruba za 8 minut) |
| Dosah pole | velký Karburátor 8 hexů, malý 4 hexy, lineární pokles k nule |
| Násobič pro nečinné | 2x |
| Pokles Víry mimo pole | -0,1 za sekundu |
| Pokles Víry doma v noci mimo pole | -0,3 za sekundu |
| Násobič růstu u nevěřících | 0,3x |
| Vliv četníka | -0,3 za sekundu, dosah 3 hexy |
| Vliv nevěřícího | -0,05 za sekundu, dosah 2 hexy |
| Vliv vůdce | až ±0,1 za sekundu podle vzdálenosti jeho Víry od 50, dosah 3 hexy |

**Poznámky**

- Člověk poslaný na místo, kde nic nedělá, je nečinný, a tedy získává Víru rychleji. To je záměr: zbytečné rozkazy něco stojí. Ubytování je zároveň skutečný limit populace a jeho umístění (v poli, nebo mimo něj) je důležité rozhodnutí.
- Klidný styl potřebuje, aby soupeřící mocnosti netlačily příliš brzy. Hra proto bude mít nastavení agresivity soupeřů a mírový režim.

## Technická rozhodnutí

Hra vzniká v Godotu 4 v typovaném GDScriptu, jako 2D izometrická hra na hexagonální mřížce. Kód je pod licencí MIT a na GitHubu veřejně od prvního dne.

| Oblast | Rozhodnutí | Poznámka |
| --- | --- | --- |
| Engine | Godot 4, aktuální stabilní verze | Aktualizovat jen záměrně, nikdy uprostřed rozpracované funkce |
| Jazyk | GDScript se statickým typováním | Výkonově kritická místa případně později v C++ (GDExtension) |
| Pohled | 2D izometrický |  |
| Mapa | Hexagonální mřížka | Viz níže |
| Architektura | Simulace oddělená od vykreslování | Stav hry běží na pevném ticku v čistém kódu, uzly Godotu ho jen zobrazují. Umožní ukládání, testy a replaye. |
| Herní data | Jednotky, budovy, vlastnosti a ceny jako textové soubory Godot Resource (.tres) | Editovatelné v inspektoru, čitelné rozdíly v gitu |
| Lokalizace | Čeština a angličtina od začátku přes překladové soubory Godotu | Žádný text natvrdo v kódu ani ve scénách |
| Grafika | Kubistický styl inspirovaný Josefem Čapkem, pixel art | Do té doby barevné tvary |
| Repozitář | GitHub, veřejný od prvního dne, Git LFS pro grafiku a zvuk |  |
| Licence | Kód MIT, grafika, hudba a příběh pod samostatnou licencí | MIT je kompatibilní se Steamworks |

**Hexagonální mřížka**

- Všech 6 sousedů je stejně daleko, takže pole Absolutna a dosahy vypadají kulatě a pohyb nemá problém s diagonálami.
- Vzdálenosti se v axiálních souřadnicích počítají jednoduše.
- TileMapLayer v Godotu hexy podporuje. AStarGrid2D ale umí jen čtvercové a izometrické mřížky, takže hledání cest poběží přes AStar2D s vlastními sousedy.
- Nevýhody: vícepolíčkové budovy potřebují tvary z hexů (1, 3 nebo 7 polí), silnice a vedení vedou cikcak a pixel art na hexech je pracnější.
- Rozhodnuto: hexy se špičkou nahoru, mírně zploštělé pro dojem izometrie, místo skutečné izometrické projekce. Návrh: dlaždice 32x32 px, šikmé hrany v poměru 2:1, řady po 24 px, interní rozlišení 960x540.

## Rizika, otevřené otázky a plán prototypu

Největší riziko je, že obracení bude působit náhodně. Prototyp musí prokázat, že smyčka Víry je zábavná, dřív než se postaví cokoli dalšího.

**Rizika**

- **Nespravedlivé obracení.** Jednotky, které se obrátí bez varování, hráče frustrují. Zmírnění: ukazatele Víry, teplotní mapa, varování ve stupni Zasažený.
- **Příliš silné řetězové reakce vůdců.** Vůdci šíří Víru postupně, ale několik věřících vůdců může přesto převrátit celou čtvrť. Zmírnění: limity dosahu a rychlosti, sesazení, četníci.
- **Příliš složitý trh.** Zmírnění: jedna cenová křivka na druh výrobku.
- **Dvě AI.** Soupeřící mocnosti i sekty potřebují AI. Zmírnění: sekty zpočátku jednoduché (šíří se, útočí na nejbližší cíl, obracejí).
- **Přetížení mikromanagementem.** Sledovat vlastnosti u mnoha jednotek je únavné. Zmírnění: malé počty jednotek, automatické přiřazování.

**Otevřené otázky**

- Jaký podíl lidí jsou vůdci a jak velký je dosah vůdce?
- Má sesazení předáka nějakou cenu (morálka, změna Víry)?
- Roste počáteční Víra nových zaměstnanců s časem hry, nebo s celkovou Vírou na mapě? Jak rychle?
- Ověřit testem velikost dlaždice 32x32 px a interní rozlišení 960x540, než vznikne první grafika.

**Rozhodnuto**

- Nevěřící: 10-20 % obyvatel, role a náklady viz Obyvatelstvo a obracení.
- Předákem může být kterýkoli dělník. 10 % začíná jako předáci. Jeden mzdový model pro všechny.
- Vůdci mohou být věřící i nevěřící. Působí postupně a nikoho neobrátí najednou.
- Četníci stojí víc než dělníci a nepracují.
- Vlastnosti se odhalují postupně, s určitou pravděpodobností.
- V první verzi žádné ovládání sekt ani spojenectví s nimi.
- Nejdřív volná hra (skirmish), kampaně později. Technika: Godot 4, typovaný GDScript, 2D izometrie, hexy, kód MIT na GitHubu (viz Technická rozhodnutí).

**Plán prototypu**

- [ ] Jeden Karburátor s polem Víry a teplotní mapou
- [ ] Dělníci s ukazateli Víry a třemi stupni
- [ ] Nečinnost zvyšuje Víru rychleji
- [ ] Vlastnosti vůdce a nevěřícího
- [ ] Jeden typ továrny s limitem vzdálenosti
- [ ] Jednoduchá cenová křivka a škrcení výroby
- [ ] Playtest: baví hráče řídit pole 15 minut?
