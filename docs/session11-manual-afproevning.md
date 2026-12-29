# Session11 manuel afprøvning på destinationsmaskinellet

## Afprøvet version

- Afprøvningsscriptet hentede spillogikken fra `d9692a4c5457dd7e232851e7d64a4922e95cd1bf`.
- Verdensmappen blev ikke oplyst i resultatet.

## Bekræftede forbedringer

- Rytterkontakten under gang blev bekræftet.
- Rytterkontakten under flyvning blev bekræftet.
- Der blev ikke observeret flimmer ved maksimal opstigning.

Disse resultater må ikke ændres tilbage under de efterfølgende rettelser. Den fælles `body`-vedhæftning og flyvehastigheden skal derfor bevares, medmindre en ny konkret måling viser en anden årsag.

## Nye observationer

### Fælles og aerial

- Tredjepersonskameraerne befinder sig for tæt på spillerfiguren og skal rykkes længere væk.
- Under flyvning ses en sort, halvtransparent pixel løsrevet fra dragen foran den venstre vinges forkant nær skulderen.

### Terrestriel

- Dragens vinger befinder sig nede mellem bagbenene.
- Dragerne tripper afsted med meget små, lynhurtige skridt, som ikke opleves som drageagtige.
- Dragerne er så godt som altid sorte, fordi de klipper med noget.

## Konsekvens for det tidligere vingebevis

De automatiserede kontaktark i Session11 viste vingerne tæt langs kroppen, men den manuelle afprøvning viser en anden faktisk placering mellem bagbenene. Kandidat D og de numeriske kontaktkrav er derfor ikke tilstrækkelige som visuelt bevis. Vingeplaceringen skal genåbnes og reproduceres i den samme tredjepersonsvisning som på destinationsmaskinellet.

## Arbejdsretning

1. Arkivér observationen som checkpoint før kodeændringer.
2. Reproducér vingeplacering, sort pixel og blokklipning med små billedderivater og kontrollerede positioner.
3. Isolér tredjepersonskameraets afstand fra rytterankerets korrekte kontaktmål.
4. Mål gangfrekvens og skridtlængde mod den faktiske kropshastighed, før gangdata ændres.
5. Bevar de bekræftede rytter- og flyveresultater og kør alle regressionstests efter hver fokuseret rettelse.
