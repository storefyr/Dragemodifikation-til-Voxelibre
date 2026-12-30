# Session13 diagnostik af tredjepersonskameraets højde

## Afgrænsning

Den forkastede FOV-løsning er ikke genindført. Produktionens kameraoffsets, rytteranker og synsvinkel er uændrede. Dette forsøg ændrer kun det visuelle testmods tredjepersonsoffset for at måle, om Y alene kan give et bedre overblik.

## Metode

`DRAGEMOD_VISUAL_CAMERA_Y` og `DRAGEMOD_VISUAL_EXPECT_CAMERA_Y` er tilføjet sammen med de allerede forberedte indstillinger `DRAGEMOD_VISUAL_LOOK_HORIZONTAL` og `DRAGEMOD_VISUAL_LOOK_VERTICAL`. Validatoren kontrollerer de faktiske returværdier fra `get_eye_offset()` og `get_fov()`.

Hver kørsel brugte samme scene og kommandoform med en entydig tom outputmappe:

```sh
DRAGEMOD_VISUAL_RIDE=1 \
DRAGEMOD_VISUAL_CAMERA_MODE=third \
DRAGEMOD_VISUAL_CAMERA_Y=10 \
DRAGEMOD_VISUAL_EXPECT_CAMERA_Y=10 \
DRAGEMOD_VISUAL_OUTPUT=<entydig-tom-mappe> \
sh tests/visual/run.sh
```

Serien blev kørt sekventielt for Y = 0, 5, 10 og 15 i `/tmp/dragemod-session13-cameray-QcK8Ex`.

## Resultat

| Y | Faktisk bag- og frontoffset | FOV | Teknisk kontrol | Billedobservation |
| --- | --- | --- | --- | --- |
| 0 | `(0,0,-5)` | 0 | Bestået | Nær udgangsvisning med beskåret drage |
| 5 | `(0,5,-5)` | 0 | Bestået | Mere himmel og stadig tæt ryttervisning |
| 10 | `(0,10,-5)` | 0 | Bestået | Dragen forskubbes yderligere ned i billedet |
| 15 | `(0,15,-5)` | 0 | Bestået | Mest himmel og mindst drageoverblik |

Førstepersonsoffset forblev `(0,20,0)`, Z forblev `-5`, og FOV-multiplikatoren forblev `false`. Alle fire PNG-filer bestod integritets- og positionskontrollerne.

[Kontaktark for Y = 0, 5, 10 og 15](session13-kamera-y-serie.jpg), 936×752 JPEG.

## Konklusion og bevisgrænse

Y alene er ikke en acceptabel kamerarettelse. Den faste blikretsning får dragen til at glide ud af billedet, og billederne måler ikke en dokumenteret større fysisk kameraafstand. Ingen produktionsværdi er ændret på dette grundlag.

En senere kandidat skal enten kombinere en dokumenteret kameraposition med en kontrolleret blikretsning eller ændre vedhæftningskæden gennem dokumenterede API-kald. Begge tredjepersonsretninger skal sammenlignes med uændret FOV og fast rytterkontakt.
