# Destinationsvalidering af kamera og genindlogging

## Kilde og afprøvet kandidat

Den nonstokastiske instans har efter den fokuserede afprøvning meddelt følgende resultater:

* **Kameraafstand er valideret.**
* **Genindlogging er valideret.**

Valideringen knyttes til den afprøvede kandidat med spillogik `98b0e035cb3922cb4e1e096eccd949bf7554e782` og scriptcommit `247e7f75de866502a7cb8121bb15c4abe4b62d4a`. Den daværende vejledning ligger i commit `2c603be5358443e73b418af29c896cf7aef3a463`.

## Genindlogging og ryttervedhæftning

Når spilleren logger ud som rytter, genopstår spilleren det korrekte sted, men er ikke længere forbundet til dragen. Dette er **forventet og acceptabel adfærd**, ikke en fejl.

Ridning er sessionslokal i den nuværende realisation. Spilleren skal genopstå frigjort på et sikkert sted i stedet for automatisk at blive låst til en dragentitet, som måske endnu ikke er aktiveret. Automatisk genmontering er ikke et krav og skal ikke indføres som en fejlrettelse.

Den accepterede kontrol er derfor:

* Spilleren genopstår korrekt og frigjort.
* Samme tæmmede og sadlede drage findes præcis én gang.
* Efterfølgende manuel montering kan gennemføres med korrekt rytteranker og rytterkontakt.

## Acceptgrænser

* Kameraafstand er accepteret og lukket som emne, medmindre en ny konkret observation fremkommer.
* Genindlogging er accepteret for de to tidligere meldte fejl: dublet eller manglende startdrage samt forkert montering eller rytteranker.
* FOV 1,50 forbliver forkastet og tilbagerullet.
* Bekræftet rotation, modelstørrelse, farver, rytterkontakt, gang, folded vinger og fravær af topfartsflimmer ændres ikke.

## Fortsat åbne emner

Denne validering omfatter **ikke** de to vingeartefakter:

* Inderste vings gennemtrængning af ryggen ved vingeslagets bund.
* Løsrevet sort eller halvtransparent pixel nær venstre skulder og vingeforkant.

Disse emner kræver separat reproduktion og måling. Ingen vingegeometri eller flyveparametre ændres på formodning. PR #14 forbliver et udkast, mens vingeomfanget er uafklaret, og valideringen alene medfører ikke integration til hovedgrenen.
